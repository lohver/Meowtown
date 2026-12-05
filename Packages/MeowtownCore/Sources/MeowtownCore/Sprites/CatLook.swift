import Foundation

/// What makes a cat look like herself: a coat plus a few features. Every cat in the catalogue has her own
/// look, and `ConsistencyTests` checks that no two cats look alike (DECISIONS.md 2026-12-05).
public enum CatFeature: String, CaseIterable, Codable, Sendable {
    // Markings
    case socks, blaze, whiteChest, locket, noseSmudge, darkTips, tailTip, earTips, eyePatch, caramelCap
    // Patterns
    case stripes, ticked, spots, points
    // Eyes
    case sleepy, oddEyes
    // Extras
    case flower
    // Shape
    case foldedEar, fluffy, long, chonky, small
}

public struct CatLook: Hashable, Sendable {
    public let coat: Coat
    /// Overrides the coat's eye colour (0xRRGGBB).
    public let eyes: UInt32?
    public let features: Set<CatFeature>

    public init(_ coat: Coat, eyes: UInt32? = nil, _ features: CatFeature...) {
        self.coat = coat
        self.eyes = eyes
        self.features = Set(features)
    }

    /// Small cats are drawn at three quarters of the usual size.
    public var sizeFactor: Double { features.contains(.small) ? 0.75 : 1 }
}

public enum EyeColour {
    public static let green: UInt32 = 0x5C8A3A
    public static let blue: UInt32 = 0x378ADD
    public static let amber: UInt32 = 0xD9822B
    public static let copper: UInt32 = 0xC8702A
    public static let gold: UInt32 = 0xE8D44D
    public static let olive: UInt32 = 0x8A9A3A
}

/// The colours of each coat, used by every sprite in the app.
public struct CoatColours: Hashable, Sendable {
    public let outline: UInt32, body: UInt32, stripe: UInt32, chest: UInt32, pink: UInt32, eye: UInt32
    public let patchA: UInt32?, patchB: UInt32?

    public static func of(_ coat: Coat) -> CoatColours {
        func c(_ o: UInt32, _ b: UInt32, _ s: UInt32, _ ch: UInt32, _ e: UInt32, _ a: UInt32? = nil, _ p: UInt32? = nil) -> CoatColours {
            CoatColours(outline: o, body: b, stripe: s, chest: ch, pink: 0xF08AA0, eye: e, patchA: a, patchB: p)
        }
        switch coat {
        case .calico: return c(0x3B2A2A, 0xFFF7EE, 0xFFF7EE, 0xFFF7EE, 0x3B2A2A, 0xE8873A, 0x2B2730)
        case .ginger: return c(0x3B2A2A, 0xF0A04B, 0xC8702A, 0xFFF7EE, 0x3B2A2A)
        case .black: return c(0x141114, 0x2B2730, 0x3D3744, 0x3D3744, 0xE8D44D)
        case .tuxedo: return c(0x141114, 0x2B2730, 0x2B2730, 0xFFFFFF, 0xE8D44D)
        case .grey: return c(0x2C2C2A, 0x9AA3AD, 0x6B7480, 0xE6E9EC, 0x2C2C2A)
        case .brown: return c(0x3B2A2A, 0xB08968, 0x7F5539, 0xEDE0D4, 0x3B2A2A)
        case .white: return c(0x5F5E5A, 0xFFFFFF, 0xF1EFE8, 0xFFFFFF, 0x378ADD)
        case .tabby: return c(0x3B2A2A, 0xC4A27A, 0x7A5A3A, 0xEFE3D2, 0x5C8A3A)
        case .cream: return c(0x6B5040, 0xF6E3C6, 0xE9CFA6, 0xFFF7EE, 0xC8702A)
        case .orangeWhite: return c(0x3B2A2A, 0xF0A04B, 0xF0A04B, 0xFFFFFF, 0x5C8A3A)
        case .tortie: return c(0x141114, 0x2B2730, 0x2B2730, 0x3D3744, 0xE8D44D, 0xC8702A, 0x5A3A28)
        case .silver: return c(0x2C2C2A, 0xD3D6DA, 0x5F6670, 0xF2F3F5, 0x5C8A3A)
        case .singapura: return c(0x4A3424, 0xD9B48A, 0xA67C52, 0xF3E4CF, 0x8A9A3A)
        case .pointed: return c(0x4A3424, 0xF3E6D0, 0xF3E6D0, 0xFFF7EE, 0x378ADD)
        case .blueGrey: return c(0x2C2C2A, 0x7D8A99, 0x6E7B8A, 0x8E9AA8, 0x5C8A3A)
        case .spotted: return c(0x3B2A2A, 0xE0B47A, 0x6B4A2A, 0xF6E6CC, 0x5C8A3A)
        case .greyWhite: return c(0x3B3B3B, 0xFFFFFF, 0xFFFFFF, 0xFFFFFF, 0xD9822B, 0x8A8F96, 0x6B7078)
        }
    }
}

/// Draws a cat's look as a grid of colours (nil is transparent), from the sitting sprite.
public enum CatArt {
    public static func pixels(_ look: CatLook) -> [[UInt32?]] {
        let f = look.features
        let k = CoatColours.of(look.coat)
        let eye = look.eyes ?? k.eye
        let white: UInt32 = 0xFFFFFF
        let grid = SpriteGrids.sit
        var m: [[UInt32?]] = grid.map { Array(repeating: nil, count: $0.count) }
        for (y, row) in grid.enumerated() {
            for (x, ch) in row.enumerated() {
                var col: UInt32?
                switch ch {
                case "o": col = k.outline
                case "b", "s":
                    if let a = k.patchA, let p = k.patchB {
                        let v = ((x / 3) * 7 + (y / 3) * 5) % 5
                        col = v < 2 ? k.body : (v < 4 ? a : p)
                    } else {
                        col = ch == "b" ? k.body : k.stripe
                    }
                    if f.contains(.ticked), (x + y) % 2 == 0 { col = k.stripe }
                    if f.contains(.stripes), x % 2 == 0, y >= 7 { col = k.stripe }
                case "c": col = k.chest
                case "p": col = k.pink
                case "e":
                    col = eye
                    if f.contains(.oddEyes), x >= 12 { col = EyeColour.gold }
                    if f.contains(.sleepy) { col = k.outline }
                default: col = nil
                }
                guard var c = col else { continue }
                let isFur = "bsc".contains(ch)
                if f.contains(.points), ch != "o", y <= 1 || (5...6).contains(y) && (10...14).contains(x) || x <= 3 || y == 14 { c = 0x5A3A28 }
                if f.contains(.caramelCap), y <= 3, "bs".contains(ch) { c = 0xB5733A }
                if f.contains(.spots), "bs".contains(ch), (x * 3 + y * 5) % 7 == 0 { c = 0x6B4A2A }
                if f.contains(.blaze), ((2...3).contains(y) && (11...12).contains(x)) || (y == 5 && (x == 11 || x == 13)) { c = white }
                if f.contains(.socks), y == 14, isFur { c = white }
                if f.contains(.whiteChest), ch == "c" { c = white }
                if f.contains(.locket), ch == "c", (8...9).contains(y) { c = white }
                if f.contains(.noseSmudge), y == 5, x == 11 || x == 13 { c = 0x8A8F96 }
                if f.contains(.darkTips), (y == 1 && (x == 9 || x == 14)) || ((11...13).contains(y) && x == 1) { c = 0x7A3A12 }
                if f.contains(.tailTip), (11...13).contains(y), x == 1, ch != "o" { c = white }
                if f.contains(.earTips), y == 1, x == 9 || x == 14 { c = 0x2B2730 }
                if f.contains(.eyePatch), (3...4).contains(y), (9...10).contains(x), ch != "o" { c = k.patchA ?? 0xE8873A }
                m[y][x] = c
            }
        }
        if f.contains(.flower) {
            for (x, y, c) in [(15, 0, UInt32(0xF4C0D1)), (16, 1, 0xF4C0D1), (15, 1, 0xF2C14E), (14, 0, 0xF4C0D1), (15, 2, 0x639922)] {
                m[y][x] = c
            }
        }
        if f.contains(.foldedEar) {
            m[0][9] = nil; m[1][8] = nil; m[1][9] = k.outline
        }
        if f.contains(.fluffy) {
            for (y, x) in [(5, 7), (6, 7), (7, 6), (4, 16), (5, 16), (8, 5), (9, 5), (12, 4), (13, 4), (10, 0), (14, 0)] where m[y][x] == nil {
                m[y][x] = k.outline
            }
        }
        if f.contains(.chonky) { m = chonk(m, outline: k.outline) }
        if f.contains(.long) {
            m = m.enumerated().map { y, r in y < 7 ? Array(repeating: nil, count: 4) + r : Array(r[..<8]) + Array(repeating: r[8], count: 4) + Array(r[8...]) }
        }
        return m
    }

    /// A wider body and round cheeks.
    private static func chonk(_ m: [[UInt32?]], outline: UInt32) -> [[UInt32?]] {
        var out: [[UInt32?]] = m.enumerated().map { y, r in
            y >= 7 ? Array(r[..<9]) + Array(repeating: r[9], count: 3) + Array(r[9...]) : Array(repeating: nil, count: 3) + r
        }
        for (y, x) in [(5, 10), (6, 10), (5, 19), (6, 19)] where out[y][x] == nil { out[y][x] = outline }
        let belly = out[11][12]
        for y in 9..<15 {
            guard let l = out[y].indices.first(where: { $0 >= 4 && out[y][$0] == outline }), l > 5, out[y][l - 1] == nil else { continue }
            out[y][l - 1] = outline
            out[y][l] = belly
        }
        return out
    }
}
