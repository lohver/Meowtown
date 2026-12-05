import Foundation

public enum OutfitSlot: String, Codable, Sendable { case head, neck }

/// Outfits earned by walking. Looks only: they never change steps, finds or seats.
public enum Outfit: String, Codable, CaseIterable, Identifiable, Sendable {
    case bellCollar, partyHat, crown, beanie, scarf, rainHat

    public var id: String { rawValue }

    public var slot: OutfitSlot {
        switch self {
        case .bellCollar, .scarf: return .neck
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
    /// Every outfit is earned by walking. The bell collar comes with your kitten.
    public static func earned(by record: WalkingRecord) -> Set<Outfit> {
        var set: Set<Outfit> = [.bellCollar]
        if record.dailySteps.contains(where: { $0 >= 10_000 }) { set.insert(.partyHat) }
        if record.bestStreak >= 7 { set.insert(.crown) }
        if record.walkedInDecember { set.insert(.beanie) }
        if record.totalSteps >= 50_000 { set.insert(.scarf) }
        // Never tied to weather (DECISIONS.md 2026-12-05): earned by walking 100,000 steps in all.
        if record.totalSteps >= 100_000 { set.insert(.rainHat) }
        return set
    }
}
