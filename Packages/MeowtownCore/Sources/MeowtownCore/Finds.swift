import Foundation

public enum FindKind: String, Codable, CaseIterable, Sendable {
    case fish, yarn, leaf, flower, wood, stone, shell, twig, lantern, goldenBell

    public var displayName: String {
        switch self {
        case .goldenBell: return "Golden bell"
        case .lantern: return "Paper lantern"
        default: return rawValue.prefix(1).uppercased() + rawValue.dropFirst()
        }
    }

    public var isRare: Bool { self == .goldenBell }
}

/// Where an owned item came from. Paid items (Phase 2) slot in without changing storage.
public enum ItemSource: String, Codable, Sendable {
    case earned, gift, purchase, club
}

/// Mochi's shelf keeps one of each kind. Extra copies are spares.
public struct Shelf: Codable, Equatable, Sendable {
    public private(set) var counts: [FindKind: Int] = [:]

    public init() {}

    public mutating func add(_ kind: FindKind, count: Int = 1) {
        counts[kind, default: 0] += count
    }

    public func count(of kind: FindKind) -> Int { counts[kind] ?? 0 }

    /// Copies beyond the one the shelf keeps.
    public func spares(of kind: FindKind) -> Int { max(0, count(of: kind) - 1) }

    /// Only spares can leave the shelf. Returns false and changes nothing if there aren't enough.
    @discardableResult
    public mutating func giveSpares(_ kind: FindKind, count: Int) -> Bool {
        guard count > 0, spares(of: kind) >= count else { return false }
        counts[kind] = self.count(of: kind) - count
        return true
    }
}

/// The surprise at the goal. Places you've uncovered add their own finds, as the new land card promises.
public enum SurpriseRules {
    public static let basePool: [FindKind] = [.leaf, .flower, .shell, .twig, .wood, .stone]
    /// One day in this many, the surprise is the rare golden bell; one in `lanternEvery`, a paper lantern.
    public static let goldenBellEvery = 23
    public static let lanternEvery = 11

    public static func pool(found: [TownMap.Landmark]) -> [FindKind] {
        // Each place you've found adds its finds again, so they turn up more often.
        basePool + found.flatMap(\.finds)
    }

    public static func surprise(dayNumber: Int, found: [TownMap.Landmark]) -> FindKind {
        if dayNumber % goldenBellEvery == 0 { return .goldenBell }
        if dayNumber % lanternEvery == 0 { return .lantern }
        let pool = pool(found: found)
        return pool[((dayNumber % pool.count) + pool.count) % pool.count]
    }
}

/// Roughly how many of each find one walker gets per day, used to size what rooms and buildings cost.
/// Assumes the goal is reached about 5 days in 7: a fish most days, a yarn most days, one goal surprise
/// rotating through six kinds, a paper lantern one goal day in eleven, and now and then a souvenir from wandering.
public enum FindRates {
    public static let goalDaysPerDay = 5.0 / 7.0

    public static func perDay(_ kind: FindKind) -> Double {
        let surprise = goalDaysPerDay / Double(SurpriseRules.basePool.count)
        let wander = 0.3 / Double(Wander.souvenirs.count)
        switch kind {
        case .fish: return 0.9
        case .yarn: return 0.8
        case .wood, .stone: return surprise
        case .leaf, .flower, .shell, .twig: return surprise + wander
        case .lantern: return goalDaysPerDay / Double(SurpriseRules.lanternEvery)
        case .goldenBell: return goalDaysPerDay / Double(SurpriseRules.goldenBellEvery)
        }
    }

    /// Days for `builders` people, each giving `share` of what they find, to gather everything in `needs`.
    public static func days(for needs: [FindKind: Int], builders: Int, share: Double = 0.5) -> Double {
        needs.map { kind, count in Double(count) / (perDay(kind) * Double(builders) * share) }.max() ?? 0
    }
}
