import Foundation

/// An area of land under clouds. Walking clears areas one at a time.
public struct LandArea: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var stepsToClear: Int
    public var stepsWalked: Int = 0

    public init(id: String, name: String, stepsToClear: Int, stepsWalked: Int = 0) {
        self.id = id
        self.name = name
        self.stepsToClear = stepsToClear
        self.stepsWalked = stepsWalked
    }

    public var isClear: Bool { stepsWalked >= stepsToClear }
    public var stepsLeft: Int { max(0, stepsToClear - stepsWalked) }
}

/// A neighbourhood of the town, such as Home meadow or Riverside market.
public struct Neighbourhood: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    public var areas: [LandArea]

    public init(id: String, name: String, areas: [LandArea]) {
        self.id = id
        self.name = name
        self.areas = areas
    }

    /// Share of the neighbourhood explored, 0 to 100, counting partly cleared areas.
    public var percentExplored: Int {
        let total = areas.reduce(0) { $0 + $1.stepsToClear }
        guard total > 0 else { return 100 }
        let done = areas.reduce(0) { $0 + min($1.stepsWalked, $1.stepsToClear) }
        return Int((Double(done) / Double(total) * 100).rounded(.down))
    }

    public var isComplete: Bool { areas.allSatisfy(\.isClear) }
    public var nextArea: LandArea? { areas.first { !$0.isClear } }

    /// Apply steps to areas in order. Returns ids of areas cleared by these steps, and any steps left over.
    public mutating func walk(_ steps: Int) -> (cleared: [String], leftover: Int) {
        var remaining = max(0, steps)
        var cleared: [String] = []
        for i in areas.indices where remaining > 0 && !areas[i].isClear {
            let used = min(remaining, areas[i].stepsLeft)
            areas[i].stepsWalked += used
            remaining -= used
            if areas[i].isClear { cleared.append(areas[i].id) }
        }
        return (cleared, remaining)
    }
}

/// A building made with friends from spare finds. Projects never fail or expire.
public struct Project: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var building: String
    public var builders: [String]               // player ids; "me" is you on your own phone

    public var kind: BuildingKind? { BuildingKind(rawValue: building) }

    /// Swaps one player id for another, for when a project travels between phones.
    public mutating func rename(_ from: String, to: String) {
        builders = builders.map { $0 == from ? to : $0 }
        if contributors.contains(from) { contributors.remove(from); contributors.insert(to) }
    }
    public var needs: [FindKind: Int]
    public private(set) var given: [FindKind: Int] = [:]
    /// Who chipped in. Friends see that someone chipped in, never how much.
    public private(set) var contributors: Set<String> = []

    public init(id: String, building: String, builders: [String], needs: [FindKind: Int]) {
        self.id = id
        self.building = building
        self.builders = builders
        self.needs = needs
    }

    public func stillNeeded(_ kind: FindKind) -> Int { max(0, (needs[kind] ?? 0) - (given[kind] ?? 0)) }

    public var percentDone: Int {
        let total = needs.values.reduce(0, +)
        guard total > 0 else { return 100 }
        let done = needs.keys.reduce(0) { $0 + min(given[$1] ?? 0, needs[$1] ?? 0) }
        return Int((Double(done) / Double(total) * 100).rounded(.down))
    }

    public var isFinished: Bool { needs.keys.allSatisfy { stillNeeded($0) == 0 } }

    /// Records a chip-in that arrived from another builder. Never takes more than is still needed.
    @discardableResult
    public mutating func record(by player: String, kind: FindKind, count: Int) -> Int {
        guard builders.contains(player) else { return 0 }
        let amount = min(max(0, count), stillNeeded(kind))
        guard amount > 0 else { return 0 }
        given[kind, default: 0] += amount
        contributors.insert(player)
        return amount
    }

    /// A builder chips in spares from their shelf. Only what's still needed is taken.
    /// Returns how many were actually given.
    @discardableResult
    public mutating func chipIn(by player: String, kind: FindKind, count: Int, from shelf: inout Shelf) -> Int {
        guard builders.contains(player) else { return 0 }
        let amount = min(count, stillNeeded(kind), shelf.spares(of: kind))
        guard amount > 0, shelf.giveSpares(kind, count: amount) else { return 0 }
        given[kind, default: 0] += amount
        contributors.insert(player)
        return amount
    }
}

/// The buildings you can make with friends.
public enum BuildingKind: String, Codable, CaseIterable, Sendable {
    case park, cafe, fountain, catTreePlaza, hawkerCentre

    public var name: String {
        switch self {
        case .park: return "Park"
        case .cafe: return "Café"
        case .fountain: return "Fountain"
        case .catTreePlaza: return "Cat-tree plaza"
        case .hawkerCentre: return "Hawker centre"
        }
    }

    /// Sized from how often each find turns up (FindRates), like the rooms: a small building takes about two weeks
    /// with one friend, the hawker centre about four weeks with four friends, each giving about half their spares.
    public var needs: [FindKind: Int] {
        switch self {
        case .park: return [.fish: 8, .leaf: 3, .flower: 2]
        case .cafe: return [.fish: 10, .yarn: 10]
        case .fountain: return [.shell: 3, .stone: 1, .fish: 4]
        case .catTreePlaza: return [.yarn: 8, .twig: 3]
        case .hawkerCentre: return [.fish: 30, .wood: 6, .stone: 6, .lantern: 4]
        }
    }

    public var isLarge: Bool { self == .hawkerCentre }
    public var friendsNeeded: ClosedRange<Int> { isLarge ? 4...8 : 1...7 }

    public var whenItOpens: String {
        switch self {
        case .park: return "Butterflies and flowers start showing up as finds, and cats can meet at the pond."
        case .cafe: return "Friends' cats drop in for a saucer of milk, and your cat brings home more yarn."
        case .fountain: return "Shells turn up more often, and the square gets a sparkly fountain."
        case .catTreePlaza: return "A giant cat tree where friends' cats climb and nap together."
        case .hawkerCentre: return "Friends' cats meet here at lunchtime, and each builder gets a stall to decorate."
        }
    }

    /// Where it stands in the town, near your house.
    public var tile: TownMap.Tile {
        switch self {
        case .park: return TownMap.Tile(13, 18)
        case .cafe: return TownMap.Tile(13, 7)
        case .fountain: return TownMap.Tile(16, 18)
        case .catTreePlaza: return TownMap.Tile(9, 18)
        case .hawkerCentre: return TownMap.Tile(19, 10)
        }
    }

    public func makeProject(id: String, starter: String, friends: [String]) -> Project? {
        guard friendsNeeded.contains(friends.count) else { return nil }
        return Project(id: id, building: rawValue, builders: [starter] + friends, needs: needs)
    }
}
