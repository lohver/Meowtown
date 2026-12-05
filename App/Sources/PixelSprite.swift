import SwiftUI
import CoreGraphics
import MeowtownCore

/// Colours for each coat, keyed by the sprite grid characters. Values are 0xRRGGBB.
struct CoatPalette: Hashable {
    var outline: UInt32, body: UInt32, stripe: UInt32, chest: UInt32, pink: UInt32, eye: UInt32
    var patchA: UInt32? = nil, patchB: UInt32? = nil   // calico patches

    static func of(_ coat: Coat) -> CoatPalette {
        switch coat {
        case .calico:
            return CoatPalette(outline: 0x3B2A2A, body: 0xFFF7EE, stripe: 0xFFF7EE, chest: 0xFFF7EE, pink: 0xF08AA0, eye: 0x3B2A2A,
                               patchA: 0xE8873A, patchB: 0x2B2730)
        case .ginger:
            return CoatPalette(outline: 0x3B2A2A, body: 0xF0A04B, stripe: 0xC8702A, chest: 0xFFF7EE, pink: 0xF08AA0, eye: 0x3B2A2A)
        case .black:
            return CoatPalette(outline: 0x141114, body: 0x2B2730, stripe: 0x3D3744, chest: 0x3D3744, pink: 0xF08AA0, eye: 0xE8D44D)
        case .tuxedo:
            return CoatPalette(outline: 0x141114, body: 0x2B2730, stripe: 0x2B2730, chest: 0xFFFFFF, pink: 0xF08AA0, eye: 0xE8D44D)
        case .grey:
            return CoatPalette(outline: 0x2C2C2A, body: 0x9AA3AD, stripe: 0x6B7480, chest: 0xE6E9EC, pink: 0xF08AA0, eye: 0x2C2C2A)
        case .brown:
            return CoatPalette(outline: 0x3B2A2A, body: 0xB08968, stripe: 0x7F5539, chest: 0xEDE0D4, pink: 0xF08AA0, eye: 0x3B2A2A)
        case .white:
            return CoatPalette(outline: 0x5F5E5A, body: 0xFFFFFF, stripe: 0xF1EFE8, chest: 0xFFFFFF, pink: 0xF08AA0, eye: 0x378ADD)
        case .tabby:
            return CoatPalette(outline: 0x3B2A2A, body: 0xC4A27A, stripe: 0x7A5A3A, chest: 0xEFE3D2, pink: 0xF08AA0, eye: 0x5C8A3A)
        case .cream:
            return CoatPalette(outline: 0x6B5040, body: 0xF6E3C6, stripe: 0xE9CFA6, chest: 0xFFF7EE, pink: 0xF08AA0, eye: 0xC8702A)
        case .orangeWhite:
            return CoatPalette(outline: 0x3B2A2A, body: 0xF0A04B, stripe: 0xF0A04B, chest: 0xFFFFFF, pink: 0xF08AA0, eye: 0x5C8A3A)
        case .tortie:
            return CoatPalette(outline: 0x141114, body: 0x2B2730, stripe: 0x2B2730, chest: 0x3D3744, pink: 0xF08AA0, eye: 0xE8D44D,
                               patchA: 0xC8702A, patchB: 0x5A3A28)
        case .silver:
            return CoatPalette(outline: 0x2C2C2A, body: 0xD3D6DA, stripe: 0x5F6670, chest: 0xF2F3F5, pink: 0xF08AA0, eye: 0x5C8A3A)
        case .singapura:
            return CoatPalette(outline: 0x4A3424, body: 0xD9B48A, stripe: 0xA67C52, chest: 0xF3E4CF, pink: 0xF08AA0, eye: 0x8A9A3A)
        }
    }

    func color(for ch: Character, x: Int, y: Int) -> UInt32? {
        switch ch {
        case "o": return outline
        case "b", "s":
            if let a = patchA, let b = patchB {
                // Calico patches in 3 x 3 blocks, matching the design board.
                let v = ((x / 3) * 7 + (y / 3) * 5) % 5
                return v < 2 ? body : (v < 4 ? a : b)
            }
            return ch == "b" ? body : stripe
        case "c": return chest
        case "p": return pink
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

    private static func render(grid: [String], palette: CoatPalette, overlays: [OutfitPixel]) -> CGImage? {
        let width = grid.first?.count ?? 0
        let top = overlays.isEmpty ? 0 : hatRoom
        let height = grid.count + top
        guard width > 0, height > 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        func put(_ x: Int, _ y: Int, _ rgb: UInt32) {
            guard x >= 0, x < width, y >= 0, y < height else { return }
            let i = (y * width + x) * 4
            bytes[i] = UInt8((rgb >> 16) & 0xFF)
            bytes[i + 1] = UInt8((rgb >> 8) & 0xFF)
            bytes[i + 2] = UInt8(rgb & 0xFF)
            bytes[i + 3] = 0xFF
        }
        for (y, row) in grid.enumerated() {
            for (x, ch) in row.enumerated() {
                if let rgb = palette.color(for: ch, x: x, y: y) { put(x, y + top, rgb) }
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

/// Shows a sprite grid with crisp, whole-number pixel scaling.
struct PixelSprite: View {
    var grid: [String]
    var coat: Coat
    var scale: CGFloat
    var flipped = false
    /// Outfits only fit the sitting pose. Hats add a little room above the head; the body stays in place.
    var outfits: [Outfit] = []

    var body: some View {
        let overlays = outfits.flatMap(\.pixels)
        let top = overlays.isEmpty ? 0 : SpriteCache.hatRoom
        let width = CGFloat(grid.first?.count ?? 0) * scale
        let height = CGFloat(grid.count + top) * scale
        Group {
            if let image = SpriteCache.image(grid: grid, palette: .of(coat), overlays: overlays) {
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
}
