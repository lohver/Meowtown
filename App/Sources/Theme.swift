import SwiftUI

extension Color {
    init(hex: UInt32) {
        self.init(.sRGB,
                  red: Double((hex >> 16) & 0xFF) / 255,
                  green: Double((hex >> 8) & 0xFF) / 255,
                  blue: Double(hex & 0xFF) / 255,
                  opacity: 1)
    }
}

/// Colours and sizes from docs/STYLE.md.
enum Theme {
    static let cream = Color(hex: 0xFFF6E9)
    static let card = Color.white
    static let ink = Color(hex: 0x3B2A2A)
    static let ink2 = Color(hex: 0x6F5449)
    static let tabBar = Color(hex: 0xFFFDF8)
    static let tabBorder = Color(hex: 0xEFE1CF)
    static let softFill = Color(hex: 0xF3E6D6)
    static let peach = Color(hex: 0xFDEBD3)
    static let cardBorder = Color(hex: 0xE6D3BF)
    static let walk = Color(hex: 0xE8873A)
    static let project = Color(hex: 0x3B6D11)
    static let highlight = Color(hex: 0xF2C14E)
    static let danger = Color(hex: 0xA32D2D)

    static let cardRadius: CGFloat = 20
    static let buttonRadius: CGFloat = 16
    static let buttonHeight: CGFloat = 50
    static let touch: CGFloat = 44
}

extension Font {
    /// Pixel titles and Mochi's voice. Falls back to a monospaced system font until the bundled font is added.
    static func pixel(_ size: CGFloat, relativeTo style: Font.TextStyle = .title2) -> Font {
        .custom("PixelifySans-SemiBold", size: size, relativeTo: style)
    }
}

struct CardBackground: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(16)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.cardRadius, style: .continuous))
    }
}

extension View {
    func card() -> some View { modifier(CardBackground()) }
}

struct PrimaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Theme.cream)
            .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
            .background(Theme.ink.opacity(configuration.isPressed ? 0.85 : 1),
                        in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
    }
}

struct SecondaryButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.body.weight(.semibold))
            .foregroundStyle(Theme.ink)
            .frame(maxWidth: .infinity, minHeight: Theme.buttonHeight)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous))
            .overlay(RoundedRectangle(cornerRadius: Theme.buttonRadius, style: .continuous)
                .strokeBorder(Theme.cardBorder, lineWidth: 1.5))
            .opacity(configuration.isPressed ? 0.85 : 1)
    }
}
