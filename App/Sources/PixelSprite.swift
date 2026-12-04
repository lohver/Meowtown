import SwiftUI
import MeowtownCore

/// Colours for each coat, keyed by the sprite grid characters.
struct CoatPalette {
    var outline: Color, body: Color, stripe: Color, chest: Color, pink: Color, eye: Color
    var patchA: Color? = nil, patchB: Color? = nil   // calico patches

    static func of(_ coat: Coat) -> CoatPalette {
        switch coat {
        case .calico:
            return CoatPalette(outline: Color(hex: 0x3B2A2A), body: Color(hex: 0xFFF7EE), stripe: Color(hex: 0xFFF7EE),
                               chest: Color(hex: 0xFFF7EE), pink: Color(hex: 0xF08AA0), eye: Color(hex: 0x3B2A2A),
                               patchA: Color(hex: 0xE8873A), patchB: Color(hex: 0x2B2730))
        case .ginger:
            return CoatPalette(outline: Color(hex: 0x3B2A2A), body: Color(hex: 0xF0A04B), stripe: Color(hex: 0xC8702A),
                               chest: Color(hex: 0xFFF7EE), pink: Color(hex: 0xF08AA0), eye: Color(hex: 0x3B2A2A))
        case .black:
            return CoatPalette(outline: Color(hex: 0x141114), body: Color(hex: 0x2B2730), stripe: Color(hex: 0x3D3744),
                               chest: Color(hex: 0x3D3744), pink: Color(hex: 0xF08AA0), eye: Color(hex: 0xE8D44D))
        case .tuxedo:
            return CoatPalette(outline: Color(hex: 0x141114), body: Color(hex: 0x2B2730), stripe: Color(hex: 0x2B2730),
                               chest: .white, pink: Color(hex: 0xF08AA0), eye: Color(hex: 0xE8D44D))
        case .grey:
            return CoatPalette(outline: Color(hex: 0x2C2C2A), body: Color(hex: 0x9AA3AD), stripe: Color(hex: 0x6B7480),
                               chest: Color(hex: 0xE6E9EC), pink: Color(hex: 0xF08AA0), eye: Color(hex: 0x2C2C2A))
        case .brown:
            return CoatPalette(outline: Color(hex: 0x3B2A2A), body: Color(hex: 0xB08968), stripe: Color(hex: 0x7F5539),
                               chest: Color(hex: 0xEDE0D4), pink: Color(hex: 0xF08AA0), eye: Color(hex: 0x3B2A2A))
        case .white:
            return CoatPalette(outline: Color(hex: 0x5F5E5A), body: .white, stripe: Color(hex: 0xF1EFE8),
                               chest: .white, pink: Color(hex: 0xF08AA0), eye: Color(hex: 0x378ADD))
        }
    }

    func color(for ch: Character, x: Int, y: Int) -> Color? {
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

/// Draws a sprite grid with crisp, whole-number pixel scaling.
struct PixelSprite: View {
    var grid: [String]
    var coat: Coat
    var scale: CGFloat
    var flipped = false

    var body: some View {
        let width = grid.first?.count ?? 0
        let palette = CoatPalette.of(coat)
        Canvas { context, _ in
            for (y, row) in grid.enumerated() {
                for (x, ch) in row.enumerated() {
                    guard let color = palette.color(for: ch, x: x, y: y) else { continue }
                    let drawX = flipped ? width - 1 - x : x
                    context.fill(Path(CGRect(x: CGFloat(drawX) * scale, y: CGFloat(y) * scale, width: scale, height: scale)),
                                 with: .color(color))
                }
            }
        }
        .frame(width: CGFloat(width) * scale, height: CGFloat(grid.count) * scale)
        .accessibilityHidden(true)
    }
}
