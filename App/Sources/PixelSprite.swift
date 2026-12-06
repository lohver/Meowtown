import SwiftUI
import CoreGraphics
import MeowtownCore

/// Colours for each coat, keyed by the sprite grid characters. Values are 0xRRGGBB.
struct CoatPalette: Hashable {
    var outline: UInt32, body: UInt32, stripe: UInt32, chest: UInt32, pink: UInt32, eye: UInt32
    var patchA: UInt32? = nil, patchB: UInt32? = nil   // calico patches

    /// Coat colours live in MeowtownCore (CoatColours), so the app and the cat looks share them.
    static func of(_ coat: Coat) -> CoatPalette {
        let k = CoatColours.of(coat)
        return CoatPalette(outline: k.outline, body: k.body, stripe: k.stripe, chest: k.chest, pink: k.pink, eye: k.eye,
                           patchA: k.patchA, patchB: k.patchB)
    }

    static func blend(_ a: UInt32, _ b: UInt32) -> UInt32 {
        func mix(_ shift: UInt32) -> UInt32 { (((a >> shift) & 0xFF) + ((b >> shift) & 0xFF)) / 2 }
        return (mix(16) << 16) | (mix(8) << 8) | mix(0)
    }

    func color(for ch: Character, x: Int, y: Int) -> UInt32? {
        switch ch {
        case "o": return outline
        case "b", "s", "z":
            if let a = patchA, let b = patchB {
                // Calico patches in 3 x 3 blocks, matching the design board.
                let v = ((x / 3) * 7 + (y / 3) * 5) % 5
                return v < 2 ? body : (v < 4 ? a : b)
            }
            return ch == "s" ? stripe : body
        case "c": return chest
        case "p": return pink
        case "k": return Self.blend(pink, body)   // blush: the nose pink softened into the fur
        case "e": return eye
        default: return nil
        }
    }
}

/// Turns sprite grids into images once and keeps them. Drawing is then just showing a cached image.
@MainActor
enum SpriteCache {
    private struct Key: Hashable { let grid: [String]; let palette: CoatPalette; let overlays: [OutfitPixel] }
    private static var images: [Key: CGImage] = [:]

    /// Rows added above the sprite so hats have room.
    static let hatRoom = 4

    static func image(grid: [String], palette: CoatPalette, overlays: [OutfitPixel] = []) -> CGImage? {
        let key = Key(grid: grid, palette: palette, overlays: overlays)
        if let cached = images[key] { return cached }
        guard let made = render(grid: grid, palette: palette, overlays: overlays) else { return nil }
        if images.count > 256 { images.removeAll() }
        images[key] = made
        return made
    }

    /// Each grid pixel is drawn as a block of this many image pixels, so eyes can have a pupil and a highlight.
    static let detail = 4
    static let pupil: UInt32 = 0x3B2A2A
    static let highlight: UInt32 = 0xFFF6EC

    private static func render(grid: [String], palette: CoatPalette, overlays: [OutfitPixel]) -> CGImage? {
        let k = detail
        let top = overlays.isEmpty ? 0 : hatRoom
        let width = (grid.first?.count ?? 0) * k
        let height = (grid.count + top) * k
        guard width > 0, height > 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        func dot(_ x: Int, _ y: Int, _ rgb: UInt32) {
            guard x >= 0, x < width, y >= 0, y < height else { return }
            let i = (y * width + x) * 4
            bytes[i] = UInt8((rgb >> 16) & 0xFF)
            bytes[i + 1] = UInt8((rgb >> 8) & 0xFF)
            bytes[i + 2] = UInt8(rgb & 0xFF)
            bytes[i + 3] = 0xFF
        }
        // Fills part of one grid pixel: columns and rows in image pixels within its block.
        func put(_ x: Int, _ y: Int, _ rgb: UInt32, cols: Range<Int> = 0..<detail, rows: Range<Int> = 0..<detail) {
            for dy in rows { for dx in cols { dot(x * k + dx, y * k + dy, rgb) } }
        }
        for (y, row) in grid.enumerated() {
            for (x, ch) in row.enumerated() {
                guard let rgb = palette.color(for: ch, x: x, y: y) else { continue }
                put(x, y + top, rgb)
                if ch == "z" {
                    // A closed eye: a little downward curve on the fur, like a sleeping or contented cat.
                    put(x, y + top, pupil, cols: 0..<1, rows: 1..<2)
                    put(x, y + top, pupil, cols: (k - 1)..<k, rows: 1..<2)
                    put(x, y + top, pupil, cols: 1..<(k - 1), rows: 2..<3)
                }
                if ch == "e" {
                    // As on the website: the iris, a dark pupil on its right half and a tiny highlight top left.
                    put(x, y + top, pupil, cols: (k / 2)..<k)
                    put(x, y + top, highlight, cols: 0..<1, rows: 0..<1)
                }
            }
        }
        for p in overlays { put(p.x, p.y + top, p.rgb) }
        guard let provider = CGDataProvider(data: Data(bytes) as CFData) else { return nil }
        return CGImage(width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4,
                       space: CGColorSpaceCreateDeviceRGB(),
                       bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedLast.rawValue),
                       provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent)
    }
}

/// Colin, the host cat, as he really is: ginger with orange eyes (Alvin's Colin).
enum Colin {
    static let eyes: UInt32 = 0xD9661A
}

/// Shows a sprite grid with crisp, whole-number pixel scaling.
struct PixelSprite: View {
    var grid: [String]
    var coat: Coat
    var scale: CGFloat
    var flipped = false
    /// Outfits only fit the sitting pose. Hats add a little room above the head; the body stays in place.
    var outfits: [Outfit] = []
    /// The shape the outfits are drawn on, so they stay on as the cat walks or lies down.
    var outfitPose: OutfitPose = .sit
    /// Overrides the coat's eye colour, for a cat with eyes of her own (Colin's are orange).
    var eyes: UInt32? = nil

    var body: some View {
        let overlays = outfits.flatMap { $0.pixels(on: outfitPose) }
        let palette = resolvedPalette
        let top = overlays.isEmpty ? 0 : SpriteCache.hatRoom
        let width = CGFloat(grid.first?.count ?? 0) * scale
        let height = CGFloat(grid.count + top) * scale
        Group {
            if let image = SpriteCache.image(grid: grid, palette: palette, overlays: overlays) {
                Image(decorative: image, scale: 1)
                    .interpolation(.none)
                    .resizable()
            } else {
                Color.clear
            }
        }
        .frame(width: width, height: height)
        .padding(.top, -CGFloat(top) * scale)
        .scaleEffect(x: flipped ? -1 : 1, y: 1)
        .accessibilityHidden(true)
    }

    private var resolvedPalette: CoatPalette {
        var palette = CoatPalette.of(coat)
        if let eyes { palette.eye = eyes }
        return palette
    }
}

/// A cat from the catalogue, drawn from her look (markings, eyes, shape). Rendered once and cached.
struct CatPortrait: View {
    let look: CatLook
    /// Size of one pixel in points, before the look's own size (small cats are drawn smaller).
    let scale: CGFloat

    var body: some View {
        let art = CatArt.pixels(look)
        let px = scale * look.sizeFactor
        let width = CGFloat(art.first?.count ?? 0) * px, height = CGFloat(art.count) * px
        Group {
            if let image = CatPortraitCache.image(for: look) {
                Image(decorative: image, scale: 1).interpolation(.none).resizable()
            } else {
                Color.clear
            }
        }
        .frame(width: width, height: height)
        .accessibilityHidden(true)
    }
}

@MainActor
enum CatPortraitCache {
    private static var images: [CatLook: CGImage] = [:]

    static func image(for look: CatLook) -> CGImage? {
        if let cached = images[look] { return cached }
        let art = CatArt.pixels(look)
        let w = art.first?.count ?? 0, h = art.count
        guard w > 0, let ctx = CGContext(data: nil, width: w, height: h, bitsPerComponent: 8, bytesPerRow: 0,
                                         space: CGColorSpaceCreateDeviceRGB(),
                                         bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
        for (y, row) in art.enumerated() {
            for (x, colour) in row.enumerated() {
                guard let c = colour else { continue }
                ctx.setFillColor(red: CGFloat((c >> 16) & 0xFF) / 255, green: CGFloat((c >> 8) & 0xFF) / 255,
                                 blue: CGFloat(c & 0xFF) / 255, alpha: 1)
                ctx.fill(CGRect(x: x, y: h - 1 - y, width: 1, height: 1))   // CoreGraphics counts rows from the bottom
            }
        }
        let image = ctx.makeImage()
        images[look] = image
        return image
    }
}
