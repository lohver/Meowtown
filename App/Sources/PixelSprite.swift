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
    private struct Key: Hashable { let grid: [String]; let palette: CoatPalette }
    private static var images: [Key: CGImage] = [:]

    static func image(grid: [String], palette: CoatPalette) -> CGImage? {
        let key = Key(grid: grid, palette: palette)
        if let cached = images[key] { return cached }
        guard let made = render(grid: grid, palette: palette) else { return nil }
        if images.count > 256 { images.removeAll() }
        images[key] = made
        return made
    }

    private static func render(grid: [String], palette: CoatPalette) -> CGImage? {
        let width = grid.first?.count ?? 0
        let height = grid.count
        guard width > 0, height > 0 else { return nil }
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        for (y, row) in grid.enumerated() {
            for (x, ch) in row.enumerated() {
                guard let rgb = palette.color(for: ch, x: x, y: y) else { continue }
                let i = (y * width + x) * 4
                bytes[i] = UInt8((rgb >> 16) & 0xFF)
                bytes[i + 1] = UInt8((rgb >> 8) & 0xFF)
                bytes[i + 2] = UInt8(rgb & 0xFF)
                bytes[i + 3] = 0xFF
            }
        }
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

    var body: some View {
        let width = CGFloat(grid.first?.count ?? 0) * scale
        let height = CGFloat(grid.count) * scale
        Group {
            if let image = SpriteCache.image(grid: grid, palette: .of(coat)) {
                Image(decorative: image, scale: 1)
                    .interpolation(.none)
                    .resizable()
            } else {
                Color.clear
            }
        }
        .frame(width: width, height: height)
        .scaleEffect(x: flipped ? -1 : 1, y: 1)
        .accessibilityHidden(true)
    }
}
