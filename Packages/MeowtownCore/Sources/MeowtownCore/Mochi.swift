import Foundation

public enum CatSex: String, Codable, CaseIterable, Sendable {
    case girl, boy, ratherNotSay

    public var subject: String { self == .girl ? "she" : self == .boy ? "he" : "they" }
    public var object: String { self == .girl ? "her" : self == .boy ? "him" : "them" }
    public var possessive: String { self == .girl ? "her" : self == .boy ? "his" : "their" }
    public var reflexive: String { self == .girl ? "herself" : self == .boy ? "himself" : "themselves" }
}

public enum Coat: String, Codable, CaseIterable, Sendable {
    case ginger, calico, black, tuxedo, grey, brown, white
    // Coats for the cats you meet (CatCatalogue). Your own kitten starts from the starters.
    case tabby, cream, orangeWhite, tortie, silver, singapura, pointed, blueGrey, spotted, greyWhite
    public static let starters: [Coat] = [.ginger, .calico, .black, .tuxedo]
}

public enum RoomKind: String, Codable, CaseIterable, Sendable {
    case livingRoom, kitchen, bedroom, bathroom, attic

    public var displayName: String {
        switch self {
        case .livingRoom: return "Living room"
        case .kitchen: return "Kitchen"
        case .bedroom: return "Bedroom"
        case .bathroom: return "Bathroom"
        case .attic: return "Attic"
        }
    }
}

/// Mochi's gentle daily rhythm: where she is at a given hour.
public enum DailyRhythm {
    public static func room(atHour hour: Int, available: [RoomKind]) -> RoomKind {
        let preferred: RoomKind
        switch hour {
        case 6..<11: preferred = .kitchen
        case 13..<17: preferred = .bedroom
        default: preferred = .livingRoom
        }
        return available.contains(preferred) ? preferred : (available.first ?? .livingRoom)
    }
}

/// Bond grows with walks and cuddles and never goes down.
public struct Bond: Codable, Equatable, Sendable {
    public private(set) var points: Int = 0
    public init(points: Int = 0) { self.points = max(0, points) }

    public mutating func add(_ amount: Int) { if amount > 0 { points += amount } }

    /// Steep enough that a level means something: about four days of walking to the first, a month or so to best
    /// buddies, and many months to forever friends (Alvin: progress shown, but not too easy).
    public static let levelThresholds = [0, 100, 300, 600, 1_000, 1_600, 2_400]
    /// Points to the next level, or nil at the top.
    public var pointsToNextLevel: Int? {
        guard level < Bond.levelThresholds.count else { return nil }
        return Bond.levelThresholds[level] - points
    }
    public static let levelNames = ["New friends", "Getting comfy", "Good pals", "Best buddies", "Inseparable", "Soulmates", "Forever friends"]

    /// Levels start at 1.
    public var level: Int {
        (Bond.levelThresholds.lastIndex { points >= $0 } ?? 0) + 1
    }
    public var levelName: String { Bond.levelNames[level - 1] }

    /// Progress through the current level, 0 to 1.
    public var progress: Double {
        let i = level - 1
        guard i + 1 < Bond.levelThresholds.count else { return 1 }
        let lo = Bond.levelThresholds[i], hi = Bond.levelThresholds[i + 1]
        return Double(points - lo) / Double(hi - lo)
    }
}

/// Up to 3 plays stored; every 1,000 steps refills one.
public struct PlayEnergy: Codable, Equatable, Sendable {
    public static let maximum = 3
    public static let stepsPerPlay = 1_000

    public private(set) var plays: Int
    private var stepsTowardsNext: Int = 0

    public init(plays: Int = PlayEnergy.maximum) { self.plays = min(max(0, plays), PlayEnergy.maximum) }

    public mutating func addSteps(_ steps: Int) {
        guard steps > 0 else { return }
        stepsTowardsNext += steps
        while stepsTowardsNext >= PlayEnergy.stepsPerPlay {
            stepsTowardsNext -= PlayEnergy.stepsPerPlay
            if plays < PlayEnergy.maximum { plays += 1 }
        }
        if plays == PlayEnergy.maximum { stepsTowardsNext = 0 }
    }

    @discardableResult
    public mutating func play() -> Bool {
        guard plays > 0 else { return false }
        plays -= 1
        return true
    }
}

/// A streak counts days at goal. One day below goal pauses it; two in a row end it.
public enum Streak {
    public static func current(daysMetGoal days: [Bool]) -> Int {
        var count = 0
        var missesInARow = 0
        for met in days.reversed() {
            if met {
                count += 1
                missesInARow = 0
            } else {
                missesInARow += 1
                if missesInARow >= 2 { break }
            }
        }
        return count
    }
}

/// Petting always gets a purr, but only the first few pets each day grow the bond,
/// so the bond stays about walking and caring every day rather than tapping fast.
public struct CuddleDay: Codable, Equatable, Sendable {
    public static let petsThatCount = 5
    public private(set) var day: String = ""
    public private(set) var count: Int = 0

    public init() {}

    /// Records a pet. Returns true if this one grows the bond.
    public mutating func pet(on today: DayKey) -> Bool {
        if day != today.description { day = today.description; count = 0 }
        count += 1
        return count <= CuddleDay.petsThatCount
    }
}

/// Where today's bond came from, so the app can show it. Walks bring the most: one point for every 500 steps today.
public struct BondDay: Codable, Equatable, Sendable {
    public enum Source: Sendable { case walk, cuddle, treat, play }
    public static let stepsPerPoint = 500

    public private(set) var day: String = ""
    public private(set) var walks = 0
    public private(set) var cuddles = 0
    public private(set) var treats = 0
    public private(set) var play = 0

    public init() {}

    public var total: Int { walks + cuddles + treats + play }

    /// Starts a new day's tally when the day changes.
    public mutating func roll(to today: DayKey) {
        if day != today.description { self = BondDay(); day = today.description }
    }

    public mutating func add(_ points: Int, from source: Source, on today: DayKey) {
        roll(to: today)
        guard points > 0 else { return }
        switch source {
        case .walk: walks += points
        case .cuddle: cuddles += points
        case .treat: treats += points
        case .play: play += points
        }
    }

    /// Bond still owed for today's steps: one point per 500 steps, counting what was already given today.
    public func walkPointsDue(steps: Int, on today: DayKey) -> Int {
        let given = day == today.description ? walks : 0
        return max(0, steps / BondDay.stepsPerPoint - given)
    }
}
