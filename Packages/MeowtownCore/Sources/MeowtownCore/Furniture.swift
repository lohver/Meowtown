import Foundation

/// Things for the living room, all earned by walking. Cat furniture adds seats for visitors; decorations never take one.
public enum Furniture: String, CaseIterable, Codable, Sendable {
    case windowPerch, lantern, fishTank, catTree
    /// Keepsakes left by rare cats you've met. Their raw values are the keepsake ids (CatCatalogue).
    case picnicBlanket, noodleBowl, fishCushion, bambooPlant, kopiCup, travelBag, smoothStone

    /// Left by a cat you met, rather than earned by walking.
    public var isKeepsake: Bool { CatCatalogue.keepsakeIDs.contains(rawValue) }

    public var displayName: String {
        switch self {
        case .windowPerch: return "Window perch"
        case .lantern: return "Lantern"
        case .fishTank: return "Fish tank"
        case .catTree: return "Cat tree"
        case .picnicBlanket: return "Picnic blanket"
        case .noodleBowl: return "Noodle bowl"
        case .fishCushion: return "Fish cushion"
        case .bambooPlant: return "Bamboo plant"
        case .kopiCup: return "Kopi cup"
        case .travelBag: return "Travel bag"
        case .smoothStone: return "Smooth stone"
        }
    }

    public var seats: Int {
        switch self {
        case .windowPerch: return 1
        case .catTree: return 2
        default: return 0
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
        case .picnicBlanket:
            // A red and white checked blanket on the floor.
            var rects = [PixelRect(96, 208, 80, 10, 0xE24B4A)]
            for i in 0..<8 { rects.append(PixelRect(96 + i * 10, i % 2 == 0 ? 208 : 213, 5, 5, 0xFFFFFF)) }
            return rects
        case .noodleBowl:
            return [PixelRect(44, 209, 16, 7, 0xFFFFFF), PixelRect(44, 209, 16, 2, 0xD85A30), PixelRect(46, 207, 12, 2, 0xF2C14E),
                    PixelRect(56, 200, 2, 9, 0x8A5A3A), PixelRect(59, 201, 2, 8, 0x8A5A3A)]
        case .fishCushion:
            return [PixelRect(230, 207, 22, 9, 0x6FB7E0), PixelRect(252, 205, 6, 13, 0x4A86C8), PixelRect(234, 209, 2, 2, 0x2F5F7A),
                    PixelRect(238, 212, 10, 2, 0x9ED6F0)]
        case .bambooPlant:
            return [PixelRect(296, 200, 14, 16, 0xC97B4A), PixelRect(298, 150, 3, 50, 0x639922), PixelRect(304, 160, 3, 40, 0x97C459),
                    PixelRect(301, 156, 6, 3, 0x97C459), PixelRect(292, 166, 6, 3, 0x639922), PixelRect(298, 170, 3, 1, 0x3B6D11)]
        case .kopiCup:
            return [PixelRect(186, 208, 9, 8, 0xFFFFFF), PixelRect(195, 210, 3, 4, 0xFFFFFF), PixelRect(187, 208, 7, 2, 0x6E4529),
                    PixelRect(184, 215, 13, 1, 0xD9DDE3)]
        case .travelBag:
            return [PixelRect(2, 198, 18, 18, 0x8A5A3A), PixelRect(2, 204, 18, 2, 0x6E4529), PixelRect(7, 194, 8, 4, 0x6E4529),
                    PixelRect(9, 195, 4, 2, 0xF6E3C6)]
        case .smoothStone:
            return [PixelRect(204, 211, 12, 5, 0x9A9A96), PixelRect(206, 210, 8, 1, 0xB9B9B4), PixelRect(207, 212, 3, 1, 0xD9DDE3)]
        }
    }
}

public enum FurnitureRules {
    /// What's been earned so far. Walking is the only way to earn furniture.
    /// Keepsake furniture comes from the cats you've met (their keepsake ids).
    public static func earned(by record: WalkingRecord, keepsakes: Set<String> = []) -> Set<Furniture> {
        var set: Set<Furniture> = []
        for id in keepsakes { if let item = Furniture(rawValue: id), item.isKeepsake { set.insert(item) } }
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
        default: return "A keepsake from a cat you meet"
        }
    }
}
