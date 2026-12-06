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

    /// Hearts for each level. At most three hearts a day, so: level 2 after a few days, best buddies after about
    /// three weeks of daily care, forever friends after several months (Alvin: progress shown, but not too easy).
    public static let levelThresholds = [0, 7, 21, 45, 90, 150, 240]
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

/// Bond is built from hearts, and a day has three to earn (Alvin: simpler, and not too easy): one for walking to
/// your goal, one for a cuddle, and one for a treat or a play. Doing more of something is still fun but adds
/// nothing, so a day of care is what counts. Hearts never go away.
public struct CareDay: Codable, Equatable, Sendable {
    public enum Heart: String, CaseIterable, Sendable { case walk, cuddle, treatOrPlay }

    public private(set) var day: String = ""
    public private(set) var earned: Set<String> = []

    public init() {}

    public func has(_ heart: Heart, on today: DayKey) -> Bool {
        day == today.description && earned.contains(heart.rawValue)
    }

    public func hearts(on today: DayKey) -> Int { day == today.description ? earned.count : 0 }

    /// Marks a heart as earned today. Returns true the first time, when it adds to the bond.
    public mutating func earn(_ heart: Heart, on today: DayKey) -> Bool {
        if day != today.description { day = today.description; earned = [] }
        return earned.insert(heart.rawValue).inserted
    }
}
