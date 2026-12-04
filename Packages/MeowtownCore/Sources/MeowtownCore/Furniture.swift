import Foundation

/// Things for the living room, all earned by walking. Cat furniture adds seats for visitors; decorations never take one.
public enum Furniture: String, CaseIterable, Codable, Sendable {
    case windowPerch, lantern, fishTank, catTree

    public var displayName: String {
        switch self {
        case .windowPerch: return "Window perch"
        case .lantern: return "Lantern"
        case .fishTank: return "Fish tank"
        case .catTree: return "Cat tree"
        }
    }

    public var seats: Int {
        switch self {
        case .windowPerch: return 1
        case .catTree: return 2
        case .lantern, .fishTank: return 0
        }
    }

    public var isCatFurniture: Bool { seats > 0 }

    /// Pixel art on the 320 x 240 living room grid.
    public var pixels: [PixelRect] {
        switch self {
        case .windowPerch:
            return [PixelRect(14, 92, 98, 8, 0xF4C0D1), PixelRect(14, 98, 98, 2, 0xD4537E), PixelRect(18, 94, 4, 4, 0xFFFFFF)]
        case .lantern:
            return [PixelRect(124, 0, 2, 38, 0x6E4529), PixelRect(114, 38, 22, 4, 0xBA7517), PixelRect(116, 42, 18, 18, 0xE24B4A),
                    PixelRect(120, 46, 10, 10, 0xF2C14E), PixelRect(114, 60, 22, 4, 0xBA7517)]
        case .fishTank:
            return [PixelRect(54, 114, 52, 32, 0x6E4529), PixelRect(57, 117, 46, 26, 0x9ED6F0), PixelRect(57, 135, 46, 8, 0xD9B38C),
                    PixelRect(62, 125, 4, 10, 0x639922), PixelRect(94, 123, 4, 12, 0x639922), PixelRect(72, 122, 10, 6, 0xE8873A),
                    PixelRect(82, 123, 4, 4, 0xE8873A), PixelRect(74, 123, 2, 2, 0x3B2A2A)]
        case .catTree:
            return [PixelRect(180, 190, 32, 8, 0x8A5A3A), PixelRect(193, 94, 6, 98, 0xC99A6B), PixelRect(193, 110, 6, 2, 0xA8744A),
                    PixelRect(193, 130, 6, 2, 0xA8744A), PixelRect(193, 170, 6, 2, 0xA8744A), PixelRect(180, 90, 32, 6, 0x8A5A3A),
                    PixelRect(182, 84, 28, 6, 0xD4537E), PixelRect(184, 140, 28, 6, 0x8A5A3A)]
        }
    }
}

public enum FurnitureRules {
    /// What's been earned so far. Walking is the only way to earn furniture.
    public static func earned(by record: WalkingRecord) -> Set<Furniture> {
        var set: Set<Furniture> = []
        if record.dailySteps.contains(where: { $0 >= 5_000 }) { set.insert(.windowPerch) }
        if record.totalSteps >= 25_000 { set.insert(.lantern) }
        if record.bestStreak >= 5 { set.insert(.fishTank) }
        if record.totalSteps >= 50_000 { set.insert(.catTree) }
        return set
    }

    /// How to earn it, for locked items.
    public static func howToEarn(_ item: Furniture) -> String {
        switch item {
        case .windowPerch: return "A 5,000 step day"
        case .lantern: return "25k steps in all"
        case .fishTank: return "A 5-day streak"
        case .catTree: return "50k steps in all"
        }
    }
}
