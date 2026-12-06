import Foundation

/// What a room costs to build and what it adds. Rooms are built from finds.
public struct RoomRecipe: Equatable, Sendable {
    public var kind: RoomKind
    public var needs: [FindKind: Int]
    public var guestSeats: Int

    public var totalNeeded: Int { needs.values.reduce(0, +) }
}

public enum RoomRecipes {
    /// Every house starts with the living room. Room for Mochi and 3 visitors.
    public static let livingRoomSeats = 3

    /// Sized to habit formation (DECISIONS.md 2026-12-05): for someone reaching their goal about 5 days a week,
    /// the kitchen comes in the first week, then about day 21, day 42, and the attic around day 66,
    /// the average time a new habit takes to stick. ProgressionTests checks this.
    public static let all: [RoomRecipe] = [
        RoomRecipe(kind: .kitchen, needs: [.fish: 4, .yarn: 2], guestSeats: 1),
        RoomRecipe(kind: .bedroom, needs: [.yarn: 8, .wood: 3], guestSeats: 1),
        RoomRecipe(kind: .bathroom, needs: [.wood: 3, .stone: 3, .shell: 2], guestSeats: 1),
        RoomRecipe(kind: .attic, needs: [.wood: 5, .twig: 3, .leaf: 3], guestSeats: 2),
    ]

    public static func recipe(for kind: RoomKind) -> RoomRecipe? { all.first { $0.kind == kind } }

    public static func guestSeats(for kind: RoomKind) -> Int {
        kind == .livingRoom ? livingRoomSeats : (recipe(for: kind)?.guestSeats ?? 0)
    }
}

/// A room being built. Finds are chipped in a few at a time; nothing is lost if you stop.
public struct RoomBuild: Codable, Equatable, Sendable {
    public var kind: RoomKind
    public private(set) var given: [FindKind: Int]

    public init(kind: RoomKind, given: [FindKind: Int] = [:]) {
        self.kind = kind
        self.given = given
    }

    public var recipe: RoomRecipe? { RoomRecipes.recipe(for: kind) }

    public func stillNeeded(_ find: FindKind) -> Int {
        max(0, (recipe?.needs[find] ?? 0) - (given[find] ?? 0))
    }

    public var isComplete: Bool {
        guard let recipe else { return true }
        return recipe.needs.allSatisfy { given[$0.key, default: 0] >= $0.value }
    }

    public var progress: Double {
        guard let recipe, recipe.totalNeeded > 0 else { return 1 }
        let done = recipe.needs.reduce(0) { $0 + min($1.value, given[$1.key, default: 0]) }
        return Double(done) / Double(recipe.totalNeeded)
    }

    /// Chips in every find that is still needed. Returns what was used.
    @discardableResult
    /// Chips in the amounts you chose, each capped at what's still needed and what you have. Returns what was used.
    @discardableResult
    public mutating func chipIn(_ amounts: [FindKind: Int], from shelf: inout Shelf) -> [FindKind: Int] {
        var used: [FindKind: Int] = [:]
        for (find, asked) in amounts.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            let amount = min(asked, stillNeeded(find), shelf.available(of: find))
            guard amount > 0, shelf.use(find, count: amount) else { continue }
            given[find, default: 0] += amount
            used[find] = amount
        }
        return used
    }

    public mutating func chipIn(from shelf: inout Shelf) -> [FindKind: Int] {
        guard let recipe else { return [:] }
        var used: [FindKind: Int] = [:]
        for find in recipe.needs.keys.sorted(by: { $0.rawValue < $1.rawValue }) {
            let amount = min(stillNeeded(find), shelf.available(of: find))
            guard amount > 0, shelf.use(find, count: amount) else { continue }
            given[find, default: 0] += amount
            used[find] = amount
        }
        return used
    }
}
