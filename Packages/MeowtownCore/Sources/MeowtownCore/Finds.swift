import Foundation

public enum FindKind: String, Codable, CaseIterable, Sendable {
    case fish, yarn, leaf, flower, wood, stone, shell, twig, lantern, goldenBell

    public var displayName: String {
        switch self {
        case .goldenBell: return "Golden bell"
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
