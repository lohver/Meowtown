import Foundation

/// Every cat you can meet, how you meet her, and the keepsake she leaves.
///
/// Rules (PRODUCT.md, DECISIONS.md 2026-12-05):
/// - Cats come from safe, everyday walking only. Nothing rewards rain, bad weather or late-night walks.
/// - The Collection's total is the number of cats in this catalogue that a player in that region can meet.
///   Your own cat and friends' cats are not counted. Phase 3 cats are not in the catalogue yet.
/// - Keepsakes are earned only by meeting the cat. Each one belongs to exactly one cat and is never sold.

public enum CatNeighbourhood: Int, Codable, CaseIterable, Sendable {
    case homeMeadow, riversideMarket, hilltopLanes

    public var name: String {
        switch self {
        case .homeMeadow: return "Home meadow"
        case .riversideMarket: return "Riverside market"
        case .hilltopLanes: return "Hilltop lanes"
        }
    }
}

/// How a cat is met.
public enum Encounter: Equatable, Sendable {
    /// Follows your cat home the first day you reach your goal.
    case firstGoal
    /// A walk of at least this many steps before 9am.
    case morningWalk(steps: Int)
    /// A day of at least this multiple of your goal.
    case bigDay(multiple: Double)
    /// Reaching your goal on a Saturday or Sunday.
    case weekendGoal
    /// Lives at a town landmark; met the first time you uncover it.
    case landmark(id: String)
    /// Drops in on a cat party; everyone there meets her.
    case catParty
    /// Lives in a neighbourhood; met now and then on ordinary walks once you're exploring it.
    case resident(CatNeighbourhood)
    /// Lives in your part of the world, from the phone's region setting (no location).
    case regional(region: String?)
}

/// What a cat leaves you.
public struct Keepsake: Equatable, Hashable, Sendable {
    public enum Kind: String, Sendable { case outfit, decoration, shelf }
    public let id: String
    public let name: String
    public let kind: Kind
}

public struct CatEntry: Identifiable, Equatable, Sendable {
    public let id: String
    public let name: String
    public let encounter: Encounter
    /// Shown before you've met her. Says what to do, never weather or time of night.
    public let hint: String
    /// Shown once you've met her.
    public let note: String
    public let story: String
    public let keepsake: Keepsake?
    public let look: CatLook

    public var coat: Coat { look.coat }

    public var isRare: Bool {
        if case .resident = encounter { return false }
        return true
    }
}

public enum CatCatalogue {
    public static let morningSteps = 1_000
    public static let morningBefore = 9            // hour
    public static let bigDayMultiple = 1.5

    public static let all: [CatEntry] = rare + regional + residents

    public static let rare: [CatEntry] = [
        CatEntry(id: "biscuit", name: "Biscuit", encounter: .firstGoal,
                 hint: "Sometimes follows your cat home", note: "Followed you home",
                 story: "A stray tuxedo with a big appetite. Follows your cat home on good days and always finds the warmest seat.",
                 keepsake: Keepsake(id: "bandana", name: "Biscuit's bandana", kind: .outfit), look: CatLook(.tuxedo, .socks, .blaze)),
        CatEntry(id: "toast", name: "Toast", encounter: .morningWalk(steps: morningSteps),
                 hint: "Likes early mornings", note: "Early riser",
                 story: "A ginger early riser who sits in the first patch of sun. Walk before 9 and you might share it.",
                 keepsake: Keepsake(id: "sunHat", name: "Sun hat", kind: .outfit), look: CatLook(.ginger, eyes: EyeColour.amber, .darkTips, .stripes)),
        CatEntry(id: "noodle", name: "Noodle", encounter: .bigDay(multiple: bigDayMultiple),
                 hint: "Turns up on big walking days", note: "Long and stretchy",
                 story: "The longest cat in town. Only stretches out for a really big walk.",
                 keepsake: Keepsake(id: "noodleBowl", name: "Noodle bowl", kind: .decoration), look: CatLook(.tabby, eyes: EyeColour.green, .long, .stripes)),
        CatEntry(id: "sunday", name: "Sunday", encounter: .weekendGoal,
                 hint: "Likes a weekend walk", note: "Weekend napper",
                 story: "A sleepy cream cat who only gets up at weekends, and only for a good walk.",
                 keepsake: Keepsake(id: "picnicBlanket", name: "Picnic blanket", kind: .decoration), look: CatLook(.cream, .chonky, .fluffy, .sleepy)),
        CatEntry(id: "koi", name: "Koi", encounter: .landmark(id: "pond"),
                 hint: "Lives by the pond", note: "Watches the fish",
                 story: "Spends all day by the pond, watching the fish and never catching one.",
                 keepsake: Keepsake(id: "fishCushion", name: "Fish cushion", kind: .decoration), look: CatLook(.white, eyes: EyeColour.blue, .eyePatch, .tailTip)),
        CatEntry(id: "bamboo", name: "Bamboo", encounter: .landmark(id: "grove"),
                 hint: "Lives in the bamboo grove", note: "Hides in the grove",
                 story: "A shy black cat you'll hear before you see, rustling through the bamboo.",
                 keepsake: Keepsake(id: "bambooPlant", name: "Bamboo plant", kind: .decoration), look: CatLook(.black, eyes: EyeColour.green, .tailTip, .foldedEar)),
        CatEntry(id: "pebble", name: "Pebble", encounter: .landmark(id: "hills"),
                 hint: "Lives on the hills", note: "Lives on the hills",
                 story: "A grey tabby who lives up on the hills, napping on warm stones and watching the town.",
                 keepsake: Keepsake(id: "smoothStone", name: "Smooth stone", kind: .shelf), look: CatLook(.grey, eyes: EyeColour.copper, .stripes, .whiteChest, .socks)),
        CatEntry(id: "jasmine", name: "Jasmine", encounter: .landmark(id: "garden"),
                 hint: "Lives in the garden", note: "Smells of jasmine",
                 story: "Helps the neighbours with the flowers, mostly by lying on them.",
                 keepsake: Keepsake(id: "flowerCrown", name: "Flower crown", kind: .outfit), look: CatLook(.tortie, .flower, .blaze)),
        CatEntry(id: "duchess", name: "Duchess", encounter: .catParty,
                 hint: "Comes to cat parties", note: "Cat parties only",
                 story: "A very grand white cat who only appears when there's a party worth attending.",
                 keepsake: Keepsake(id: "tiara", name: "Tiara", kind: .outfit), look: CatLook(.white, eyes: EyeColour.blue, .fluffy, .oddEyes)),
    ]

    /// One regional cat for everyone, so the total is the same everywhere. Singapore gets a Singapura;
    /// everywhere else meets Atlas, a cat who has been everywhere.
    public static let regional: [CatEntry] = [
        CatEntry(id: "singapura", name: "Kaya", encounter: .regional(region: "SG"),
                 hint: "Lives somewhere near you", note: "A Singapura, from here",
                 story: "A Singapura, one of the smallest cats in the world and born right here.",
                 keepsake: Keepsake(id: "kopiCup", name: "Kopi cup", kind: .decoration), look: CatLook(.singapura, eyes: EyeColour.olive, .ticked, .small)),
        CatEntry(id: "atlas", name: "Atlas", encounter: .regional(region: nil),
                 hint: "Lives somewhere near you", note: "Has been everywhere",
                 story: "A well-travelled cat who has napped in every town and still likes yours best.",
                 keepsake: Keepsake(id: "travelBag", name: "Travel bag", kind: .decoration), look: CatLook(.silver, eyes: EyeColour.green, .stripes, .foldedEar, .earTips)),
    ]

    /// Everyday neighbourhood cats, met now and then on ordinary walks. No keepsake; the meeting is the fun.
    /// Their names work anywhere in the world; local flavour belongs only to the regional cat.
    public static let residents: [CatEntry] = [
        resident("mango", "Mango", CatLook(.ginger), .homeMeadow, "Sits on every fence in the meadow."),
        resident("pudding", "Pudding", CatLook(.cream, .chonky, .caramelCap), .homeMeadow, "Soft, round and always on the next doorstep."),
        resident("ash", "Ash", CatLook(.silver, .sleepy), .homeMeadow, "Quiet and quick. Gone before you can say hello, most days."),
        resident("bean", "Bean", CatLook(.black, .small), .homeMeadow, "Small, black and very sure the meadow belongs to them."),
        resident("lulu", "Lulu", CatLook(.calico), .homeMeadow, "Greets every walker like an old friend."),
        resident("hazel", "Hazel", CatLook(.brown, .socks), .riversideMarket, "Knows which stall drops the most fish."),
        resident("nori", "Nori", CatLook(.grey, .foldedEar), .riversideMarket, "Naps on the warm boxes by the river."),
        resident("toffee", "Toffee", CatLook(.tortie, .whiteChest), .riversideMarket, "Sweet, a little sticky, and always under a table."),
        resident("waffle", "Waffle", CatLook(.spotted, .spots), .riversideMarket, "Sits by the bakery stall and supervises."),
        resident("olive", "Olive", CatLook(.pointed, .points), .riversideMarket, "Strong opinions about who gets the last fish."),
        resident("cloud", "Cloud", CatLook(.white, .small), .hilltopLanes, "So fluffy you might mistake this cat for the sky."),
        resident("smudge", "Smudge", CatLook(.greyWhite), .hilltopLanes, "A tuxedo with one grey smudge on the nose."),
        resident("fig", "Fig", CatLook(.blueGrey), .hilltopLanes, "Sits on the highest step and watches the town."),
        resident("maple", "Maple", CatLook(.orangeWhite, .blaze, .socks, .whiteChest, .tailTip), .hilltopLanes, "Collects leaves. Not on purpose."),
        resident("pip", "Pip", CatLook(.tabby, .small), .hilltopLanes, "The smallest cat on the hill and the loudest."),
    ]

    private static func resident(_ id: String, _ name: String, _ look: CatLook, _ place: CatNeighbourhood, _ story: String) -> CatEntry {
        CatEntry(id: id, name: name, encounter: .resident(place),
                 hint: "Lives in \(place.name)", note: place.name, story: story, keepsake: nil, look: look)
    }

    /// The cats a player in this region can meet. This is the Collection's total.
    public static func collectible(region: String?) -> [CatEntry] {
        all.filter { entry in
            guard case .regional(let r) = entry.encounter else { return true }
            return r == (isSingapore(region) ? "SG" : nil)
        }
    }

    public static func entry(_ id: String) -> CatEntry? { all.first { $0.id == id } }

    /// Every keepsake id, and the keepsakes left by the cats you've met.
    public static let keepsakeIDs: Set<String> = Set(all.compactMap { $0.keepsake?.id })
    public static func keepsakes(fromMet met: Set<String>) -> Set<String> {
        Set(all.filter { met.contains($0.id) }.compactMap { $0.keepsake?.id })
    }

    /// How many of the collectible cats you've met. Your own cat and friends' cats don't count.
    public static func metCount(_ met: Set<String>, region: String?) -> Int {
        collectible(region: region).filter { met.contains($0.id) }.count
    }

    static func isSingapore(_ region: String?) -> Bool { region?.uppercased() == "SG" }
}

/// Today's walk, for deciding who turns up.
public struct WalkDay: Sendable {
    public var steps: Int
    public var stepsBeforeMorningCutoff: Int
    public var goal: Int
    public var isWeekend: Bool
    public var isFirstGoalDay: Bool
    /// Days you've reached your goal, counting today if you reached it.
    public var goalDaysSoFar: Int

    public init(steps: Int, stepsBeforeMorningCutoff: Int, goal: Int, isWeekend: Bool, isFirstGoalDay: Bool, goalDaysSoFar: Int = 0) {
        self.steps = steps
        self.stepsBeforeMorningCutoff = stepsBeforeMorningCutoff
        self.goal = goal
        self.isWeekend = isWeekend
        self.isFirstGoalDay = isFirstGoalDay
        self.goalDaysSoFar = goalDaysSoFar
    }

    public var reachedGoal: Bool { steps >= goal }
}

public enum EncounterRules {
    /// A rare cat whose condition is met turns up by chance, and for certain by the third qualifying walk.
    public static let rareCertainBy = 3
    /// Everyday cats: a walk of at least this many steps can bring one, and one comes for certain by the fourth such day.
    public static let residentMinSteps = 2_000
    public static let residentCertainBy = 4
    /// Your regional cat comes looking for you once you've reached your goal on this many days.
    public static let regionalGoalDays = 7

    /// True when the day meets this cat's walking condition. Landmarks and parties are met elsewhere.
    public static func qualifies(_ encounter: Encounter, day: WalkDay) -> Bool {
        switch encounter {
        case .firstGoal: return day.isFirstGoalDay && day.reachedGoal
        case .morningWalk(let steps): return day.stepsBeforeMorningCutoff >= steps
        case .bigDay(let multiple): return Double(day.steps) >= Double(day.goal) * multiple
        case .weekendGoal: return day.isWeekend && day.reachedGoal
        case .resident: return day.steps >= residentMinSteps
        case .regional: return day.reachedGoal && day.goalDaysSoFar >= regionalGoalDays
        case .landmark, .catParty: return false
        }
    }

    /// How many qualifying walks it can take before she's certain. Biscuit's day only happens once, so she always comes.
    public static func certainBy(_ encounter: Encounter) -> Int {
        switch encounter {
        case .firstGoal: return 1
        case .resident: return residentCertainBy
        default: return rareCertainBy
        }
    }

    /// Whether a cat turns up, given how many earlier qualifying walks didn't bring her.
    /// `roll` is a number from 0 up to 1, so tests can choose it.
    public static func turnsUp(missesSoFar: Int, certainBy: Int, roll: Double) -> Bool {
        if missesSoFar + 1 >= certainBy { return true }
        return roll < 1 / Double(certainBy - missesSoFar)
    }

    /// Everyday cats you could meet: residents of every neighbourhood you've reached that you haven't met yet.
    public static func residentsInReach(of town: TownMap, met: Set<String>) -> [CatEntry] {
        let reached = town.areasCleared / TownMap.areasPerNeighbourhood
        return CatCatalogue.residents.filter { entry in
            guard case .resident(let place) = entry.encounter else { return false }
            return place.rawValue <= reached && !met.contains(entry.id)
        }
    }

    /// The landmark cats met by uncovering land between two step counts.
    public static func landmarkCats(from oldSteps: Int, to newSteps: Int) -> [CatEntry] {
        let found = Set(TownMap.newlyFound(from: oldSteps, to: newSteps).map(\.id))
        return CatCatalogue.rare.filter { if case .landmark(let id) = $0.encounter { return found.contains(id) }; return false }
    }
}

/// Who might turn up on today's walk, and the record of walks that didn't bring them yet.
/// Each cat gets at most one try a day; a miss makes the next try likelier, so a cat is certain by its limit.
public struct EncounterProgress: Codable, Equatable, Sendable {
    /// Qualifying walks so far that didn't bring each cat.
    public private(set) var misses: [String: Int] = [:]
    /// The last day each cat was tried, so one day never counts twice.
    public private(set) var lastTried: [String: String] = [:]
    /// The day a new cat last turned up. Optional so progress saved before it existed still loads.
    public private(set) var lastMetDay: String?

    public init() {}

    /// Tries each candidate whose condition today's walk meets, in order, and stops at the first who turns up:
    /// one new cat a day at most, so meetings stay special. Candidates not reached keep their try for later today.
    public mutating func meet(from candidates: [CatEntry], on day: DayKey, walk: WalkDay, roll: () -> Double) -> CatEntry? {
        guard lastMetDay != day.description else { return nil }
        for entry in candidates where EncounterRules.qualifies(entry.encounter, day: walk) {
            guard lastTried[entry.id] != day.description else { continue }
            lastTried[entry.id] = day.description
            let missed = misses[entry.id] ?? 0
            if EncounterRules.turnsUp(missesSoFar: missed, certainBy: EncounterRules.certainBy(entry.encounter), roll: roll()) {
                misses[entry.id] = nil
                lastMetDay = day.description
                return entry
            }
            misses[entry.id] = missed + 1
        }
        return nil
    }
}

extension EncounterRules {
    /// Cats a walk can bring today: the walk-based rare cats and your region's cat you haven't met, then the first
    /// everyday cat in reach. Biscuit (first goal), landmark and party cats are met in their own moments.
    public static func walkCandidates(met: Set<String>, town: TownMap, region: String?) -> [CatEntry] {
        let rare = CatCatalogue.collectible(region: region).filter { entry in
            guard !met.contains(entry.id) else { return false }
            switch entry.encounter {
            case .morningWalk, .bigDay, .weekendGoal, .regional: return true
            default: return false
            }
        }
        return rare + residentsInReach(of: town, met: met).prefix(1)
    }
}
