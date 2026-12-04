import Foundation

/// The town map: a square of tiles around your house, under clouds until you walk.
/// Everything here is worked out from one number, the steps you've walked since you adopted your cat,
/// so the map never goes backwards and needs no other saved state.
public struct TownMap: Equatable, Sendable {
    public static let size = 24                 // tiles across and down
    public static let tilesPerArea = 12
    public static let stepsPerArea = 2_300      // PRODUCT.md: about 2,000-2,500 (tune)
    /// Tiles around the house that start uncovered, so day one isn't all clouds.
    public static let startingTiles = 36
    public static let areasPerNeighbourhood = 16

    public struct Tile: Hashable, Sendable {
        public let x: Int, y: Int
        public init(_ x: Int, _ y: Int) { self.x = x; self.y = y }
    }

    public struct Landmark: Equatable, Sendable {
        public let id: String
        public let name: String
        public let tile: Tile
        public let story: String
        public let finds: [FindKind]
    }

    public let exploreSteps: Int

    public init(exploreSteps: Int) { self.exploreSteps = max(0, exploreSteps) }

    /// A friend's town, from the areas they share.
    public init(areas: Int) { self.init(exploreSteps: max(0, areas) * Self.stepsPerArea) }

    /// Steps walked for a friend become whole areas to send; the rest waits for next time.
    public static func helpToSend(steps: Int) -> (areas: Int, leftover: Int) {
        let s = max(0, steps)
        return (s / stepsPerArea, s % stepsPerArea)
    }

    /// Every tile, nearest the house first, so clouds clear outwards from home.
    public static let tilesInOrder: [Tile] = {
        let c = Double(size - 1) / 2
        var all: [Tile] = []
        for y in 0..<size { for x in 0..<size { all.append(Tile(x, y)) } }
        return all.sorted { a, b in
            let da = max(abs(Double(a.x) - c), abs(Double(a.y) - c)), db = max(abs(Double(b.x) - c), abs(Double(b.y) - c))
            if da != db { return da < db }
            let ea = (Double(a.x) - c) * (Double(a.x) - c) + (Double(a.y) - c) * (Double(a.y) - c)
            let eb = (Double(b.x) - c) * (Double(b.x) - c) + (Double(b.y) - c) * (Double(b.y) - c)
            if ea != eb { return ea < eb }
            return (a.y, a.x) < (b.y, b.x)
        }
    }()

    public static let landmarks: [Landmark] = [
        Landmark(id: "pond", name: "The pond", tile: Tile(7, 6),
                 story: "A still little pond. Fish like it here, and so do cats who like watching fish.", finds: [.fish, .stone]),
        Landmark(id: "grove", name: "The bamboo grove", tile: Tile(17, 8),
                 story: "A quiet grove past the pond. New finds live here, and it's a good source of wood.", finds: [.wood, .leaf]),
        Landmark(id: "hills", name: "The hills", tile: Tile(18, 16),
                 story: "Gentle hills with a view over the town. Stones everywhere, and the odd shell.", finds: [.stone, .shell]),
        Landmark(id: "garden", name: "The community garden", tile: Tile(5, 17),
                 story: "Neighbours grow flowers here. Your cat comes back smelling of jasmine.", finds: [.flower, .twig]),
    ]

    public var areasCleared: Int { exploreSteps / Self.stepsPerArea }
    public var stepsToNextArea: Int { Self.stepsPerArea - exploreSteps % Self.stepsPerArea }

    public var uncoveredCount: Int { min(Self.size * Self.size, Self.startingTiles + areasCleared * Self.tilesPerArea) }

    public func isUncovered(_ tile: Tile) -> Bool {
        guard let index = Self.order[tile] else { return false }
        return index < uncoveredCount
    }

    /// The smallest square of tiles holding all the explored land, for the town postcard.
    public var exploredSquare: (x: Int, y: Int, side: Int) {
        let tiles = Self.tilesInOrder.prefix(uncoveredCount)
        let xs = tiles.map(\.x), ys = tiles.map(\.y)
        guard let minX = xs.min(), let maxX = xs.max(), let minY = ys.min(), let maxY = ys.max() else {
            return (Self.homeTile.x, Self.homeTile.y, 1)
        }
        let side = max(maxX - minX, maxY - minY) + 1
        return (min(minX, Self.size - side), min(minY, Self.size - side), side)
    }

    public var isAllExplored: Bool { uncoveredCount >= Self.size * Self.size }

    /// The neighbourhood you're exploring now, and how much of it is done.
    public var neighbourhood: (name: String, percent: Int) {
        let index = areasCleared / Self.areasPerNeighbourhood
        let names = ["Home meadow", "Riverside market", "Hilltop lanes"]
        let name = names[min(index, names.count - 1)]
        let within = areasCleared % Self.areasPerNeighbourhood
        let partial = Double(Self.stepsPerArea - stepsToNextArea) / Double(Self.stepsPerArea)
        let percent = Int(((Double(within) + partial) / Double(Self.areasPerNeighbourhood) * 100).rounded(.down))
        return (name, min(99, percent))
    }

    /// Landmarks you've uncovered so far.
    public var foundLandmarks: [Landmark] { Self.landmarks.filter { isUncovered($0.tile) } }

    /// Landmarks uncovered between two step totals: what a walk just found.
    public static func newlyFound(from oldSteps: Int, to newSteps: Int) -> [Landmark] {
        let before = Set(TownMap(exploreSteps: oldSteps).foundLandmarks.map(\.id))
        return TownMap(exploreSteps: newSteps).foundLandmarks.filter { !before.contains($0.id) }
    }

    /// Where friends' houses go: close friends nearest, in a ring around yours.
    public static func houseTile(forFriendAt index: Int) -> Tile {
        let spots = [Tile(14, 9), Tile(9, 14), Tile(14, 14), Tile(9, 9), Tile(16, 11), Tile(7, 12), Tile(12, 16), Tile(12, 7)]
        return spots[index % spots.count]
    }

    public static let homeTile = Tile(11, 11)

    private static let order: [Tile: Int] = {
        var map: [Tile: Int] = [:]
        for (i, t) in tilesInOrder.enumerated() { map[t] = i }
        return map
    }()
}
