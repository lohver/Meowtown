import Foundation

/// Treats cooked in the kitchen from spare finds. Your cat loves them more than a plain fish,
/// and they make nice gifts. Cooking never uses your last one of anything.
public enum Treat: String, Codable, CaseIterable, Sendable {
    case fishBiscuit, seaweedRoll, flowerCookie

    public var name: String {
        switch self {
        case .fishBiscuit: return "Fish biscuit"
        case .seaweedRoll: return "Seaweed roll"
        case .flowerCookie: return "Flower cookie"
        }
    }

    public var recipe: [FindKind: Int] {
        switch self {
        case .fishBiscuit: return [.fish: 2]
        case .seaweedRoll: return [.fish: 1, .leaf: 1]
        case .flowerCookie: return [.flower: 1, .twig: 1]
        }
    }

    /// Bond from feeding it to your own cat. A plain fish gives 3.
    public static let bond = 5

    /// True when the shelf has enough spares for the recipe.
    public func canCook(from shelf: Shelf) -> Bool {
        recipe.allSatisfy { shelf.spares(of: $0.key) >= $0.value }
    }

    /// Takes the spares for one treat off the shelf. Changes nothing if there aren't enough.
    public func cook(from shelf: inout Shelf) -> Bool {
        guard canCook(from: shelf) else { return false }
        for (kind, amount) in recipe { shelf.giveSpares(kind, count: amount) }
        return true
    }
}

/// The treat jar in the kitchen.
public struct TreatJar: Codable, Equatable, Sendable {
    public private(set) var counts: [Treat: Int] = [:]
    public init() {}
    public func count(of treat: Treat) -> Int { counts[treat] ?? 0 }
    public var total: Int { counts.values.reduce(0, +) }
    public mutating func add(_ treat: Treat) { counts[treat] = count(of: treat) + 1 }
    /// Takes one out. Returns false if there are none.
    public mutating func take(_ treat: Treat) -> Bool {
        guard count(of: treat) > 0 else { return false }
        counts[treat] = count(of: treat) - 1
        return true
    }
    /// The treat to give your own cat first: whichever you have most of.
    public var first: Treat? { Treat.allCases.filter { count(of: $0) > 0 }.max { count(of: $0) < count(of: $1) } }
}
