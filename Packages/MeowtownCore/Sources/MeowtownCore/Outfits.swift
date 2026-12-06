import Foundation

public enum OutfitSlot: String, Codable, Sendable { case head, neck }

/// Outfits earned by walking, and keepsakes left by rare cats you meet. Looks only: they never change steps, finds
/// or seats. A keepsake outfit's raw value is its keepsake id (CatCatalogue).
public enum Outfit: String, Codable, CaseIterable, Identifiable, Sendable {
    case bellCollar, partyHat, crown, beanie, scarf, rainHat
    case bandana, sunHat, flowerCrown, tiara

    /// Left by a cat you met, rather than earned by walking.
    public var isKeepsake: Bool { CatCatalogue.keepsakeIDs.contains(rawValue) }

    public var id: String { rawValue }

    public var slot: OutfitSlot {
        switch self {
        case .bellCollar, .scarf, .bandana: return .neck
        default: return .head
        }
    }

    public var pixels: [OutfitPixel] {
        switch self {
        case .partyHat: return OutfitArt.partyHat
        case .bellCollar: return OutfitArt.bellCollar
        case .beanie: return OutfitArt.beanie
        case .scarf: return OutfitArt.scarf
        case .crown: return OutfitArt.crown
        case .rainHat: return OutfitArt.rainHat
        case .bandana: return OutfitArt.bandana
        case .sunHat: return OutfitArt.sunHat
        case .flowerCrown: return OutfitArt.flowerCrown
        case .tiara: return OutfitArt.tiara
        }
    }
}

/// What has been walked so far, for deciding which outfits are earned.
public struct WalkingRecord: Sendable {
    public var dailySteps: [Int]          // oldest first
    public var bestStreak: Int
    public var walkedInDecember: Bool

    public init(dailySteps: [Int], bestStreak: Int, walkedInDecember: Bool) {
        self.dailySteps = dailySteps
        self.bestStreak = bestStreak
        self.walkedInDecember = walkedInDecember
    }

    public var totalSteps: Int { dailySteps.reduce(0, +) }
}

public enum OutfitRules {
    /// Outfits are earned by walking, and keepsake outfits come from the cats you've met (their keepsake ids).
    /// The bell collar comes with your kitten.
    public static func earned(by record: WalkingRecord, keepsakes: Set<String> = []) -> Set<Outfit> {
        var set: Set<Outfit> = [.bellCollar]
        for id in keepsakes { if let outfit = Outfit(rawValue: id), outfit.isKeepsake { set.insert(outfit) } }
        if record.dailySteps.contains(where: { $0 >= 10_000 }) { set.insert(.partyHat) }
        if record.bestStreak >= 7 { set.insert(.crown) }
        if record.walkedInDecember { set.insert(.beanie) }
        if record.totalSteps >= 50_000 { set.insert(.scarf) }
        // Never tied to weather (DECISIONS.md 2026-12-05): earned by walking 100,000 steps in all.
        if record.totalSteps >= 100_000 { set.insert(.rainHat) }
        return set
    }
}

/// Which body shape an outfit is drawn on. Outfits are drawn for the sitting cat; the other shapes move them to
/// where the head and neck are, so a hat or collar stays on while the cat walks or lies down (Alvin).
public enum OutfitPose: Sendable {
    case sit, walk, lie

    /// How far the head and the neck sit from where they are on the sitting cat, in sprite pixels.
    var offsets: (head: (Int, Int), neck: (Int, Int)) {
        switch self {
        case .sit: return ((0, 0), (0, 0))
        case .walk: return ((4, 0), (4, 0))
        case .lie: return ((5, 0), (5, 1))
        }
    }
}

extension Outfit {
    public func pixels(on pose: OutfitPose) -> [OutfitPixel] {
        let (dx, dy) = slot == .head ? pose.offsets.head : pose.offsets.neck
        return pixels.map { OutfitPixel($0.x + dx, $0.y + dy, $0.rgb) }
    }
}
