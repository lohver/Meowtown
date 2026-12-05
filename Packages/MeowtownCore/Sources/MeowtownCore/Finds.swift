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
