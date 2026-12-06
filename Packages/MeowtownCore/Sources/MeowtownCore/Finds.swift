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

/// Everything your cat has found. Every find can be used to build, cook or give (Alvin: no spares).
public struct Shelf: Codable, Equatable, Sendable {
    public private(set) var counts: [FindKind: Int] = [:]

    public init() {}

    public mutating func add(_ kind: FindKind, count: Int = 1) {
        counts[kind, default: 0] += count
    }

    public func count(of kind: FindKind) -> Int { counts[kind] ?? 0 }

    /// How many can be used. All of them: nothing is kept back (Alvin: no spares).
    public func available(of kind: FindKind) -> Int { count(of: kind) }

    /// Uses finds to build, cook or give. Returns false and changes nothing if there aren't enough.
    @discardableResult
    public mutating func use(_ kind: FindKind, count: Int) -> Bool {
        guard count > 0, available(of: kind) >= count else { return false }
        counts[kind] = self.count(of: kind) - count
        return true
    }
}

/// The surprise at the goal, counted per player so it doesn't depend on which days you walk.
/// Every other surprise is a building material (wood, then stone); the rest rotate through the other finds,
/// and places you've uncovered add their own finds to that rotation, as their cards promise. Each player
/// starts the rotation at a different point. One surprise in 23 is a golden bell, one in 11 a paper lantern.
public enum SurpriseRules {
    public static let basePool: [FindKind] = [.leaf, .flower, .shell, .twig, .wood, .stone]
    public static let otherFinds: [FindKind] = [.leaf, .flower, .shell, .twig]
    public static let goldenBellEvery = 23
    public static let lanternEvery = 11

    /// The finds that rotate between building materials, with places you've found adding theirs.
    public static func rotation(found: [TownMap.Landmark]) -> [FindKind] {
        otherFinds + found.flatMap(\.finds).filter { $0 != .wood && $0 != .stone }
    }

    /// The surprise for a player's `number`th goal surprise (counting from 0). `offset` varies the rotation per player.
    public static func surprise(number: Int, offset: Int, found: [TownMap.Landmark]) -> FindKind {
        let n = max(0, number)
        if n % goldenBellEvery == goldenBellEvery - 1 { return .goldenBell }
        if n % lanternEvery == lanternEvery - 1 { return .lantern }
        if n % 2 == 0 { return (n / 2) % 2 == 0 ? .wood : .stone }
        let others = rotation(found: found)
        return others[((n / 2) + abs(offset)) % others.count]
    }
}

/// Roughly how many of each find one walker gets per day, used to size what rooms and buildings cost.
/// Assumes the goal is reached about 5 days in 7: a fish most days, a yarn most days, one goal surprise
/// (see SurpriseRules), and now and then a souvenir from wandering.
public enum FindRates {
    public static let goalDaysPerDay = 5.0 / 7.0

    public static func perDay(_ kind: FindKind) -> Double {
        // Share of surprises that aren't a bell or a lantern; half of those are wood or stone.
        let usable = 1 - 1 / Double(SurpriseRules.lanternEvery) - 1 / Double(SurpriseRules.goldenBellEvery)
        let material = goalDaysPerDay * usable / 4
        let other = goalDaysPerDay * usable / 2 / Double(SurpriseRules.otherFinds.count)
        let wander = 0.3 / Double(Wander.souvenirs.count)
        switch kind {
        case .fish: return 0.9
        case .yarn: return 0.8
        case .wood, .stone: return material
        case .leaf, .flower, .shell, .twig: return other + wander
        case .lantern: return goalDaysPerDay / Double(SurpriseRules.lanternEvery)
        case .goldenBell: return goalDaysPerDay / Double(SurpriseRules.goldenBellEvery)
        }
    }

    /// Days for `builders` people, each giving `share` of what they find, to gather everything in `needs`.
    public static func days(for needs: [FindKind: Int], builders: Int, share: Double = 0.5) -> Double {
        needs.map { kind, count in Double(count) / (perDay(kind) * Double(builders) * share) }.max() ?? 0
    }
}
