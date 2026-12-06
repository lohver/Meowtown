import Foundation

/// A friend you've added. Only added friends can see or visit you.
public struct Friend: Codable, Equatable, Identifiable, Sendable {
    public var id: String          // CloudKit user record name, or a demo id
    public var name: String
    public var catName: String
    public var coat: Coat
    public var personality: Personality
    public var status: CatStatus
    public var stepsShared: Int?   // only if they turned on sharing, rounded
    public var wall: WallStyle?   // nil for the default cream walls
    /// How many areas of their town are explored, so friends can look around it.
    /// Shared in areas, never steps: friends see the land, not the walking behind it.
    public var townAreas: Int?

    public init(id: String, name: String, catName: String, coat: Coat, personality: Personality,
                status: CatStatus, stepsShared: Int? = nil) {
        self.id = id
        self.name = name
        self.catName = catName
        self.coat = coat
        self.personality = personality
        self.status = status
        self.stepsShared = stepsShared.map(FriendRules.roundedSteps)
    }
}

/// The wallpaper in a living room, so every friend's home looks like theirs.
public enum WallStyle: String, Codable, CaseIterable, Sendable {
    case cream, blue, mint, lilac

    /// Wall colour and stripe colour.
    public var colours: (wall: UInt32, stripe: UInt32) {
        switch self {
        case .cream: return (0xF6E3C6, 0xF0D6B2)
        case .blue: return (0xDFE9F3, 0xCFDDEB)
        case .mint: return (0xDFF1E6, 0xCDE7D6)
        case .lilac: return (0xE9E3F3, 0xDCD3EC)
        }
    }

    /// Repaints the living room's walls.
    public func paint(_ rects: [PixelRect]) -> [PixelRect] {
        guard self != .cream else { return rects }
        let from = WallStyle.cream.colours, to = colours
        return rects.map { r in
            if r.rgb == from.wall { return PixelRect(r.x, r.y, r.w, r.h, to.wall) }
            if r.rgb == from.stripe { return PixelRect(r.x, r.y, r.w, r.h, to.stripe) }
            return r
        }
    }
}

/// Each cat has a personality that changes how visits go.
public enum Personality: String, Codable, CaseIterable, Sendable {
    case shy, playful, sleepy, curious

    /// What a cat with this personality likes first when you visit.
    public var likesFirst: VisitAction {
        switch self {
        case .shy: return .slowBlink
        case .playful: return .playTogether
        case .sleepy: return .headRub
        case .curious: return .treat
        }
    }
}

public enum VisitAction: String, Codable, CaseIterable, Sendable {
    case slowBlink, headRub, playTogether, treat
}

/// What a friend's cat is doing, as friends see it. Never step counts.
public struct CatStatus: Codable, Equatable, Sendable {
    public enum Activity: String, Codable, Sendable { case atHome, asleep, visiting, exploring }

    public var activity: Activity
    public var room: RoomKind
    public var visitingFriendID: String?
    public var guests: Int
    public var seats: Int
    public var quietHours: Bool
    public var updated: Date

    public init(activity: Activity, room: RoomKind = .livingRoom, visitingFriendID: String? = nil,
                guests: Int = 0, seats: Int = 3, quietHours: Bool = true, updated: Date = Date()) {
        self.activity = activity
        self.room = room
        self.visitingFriendID = visitingFriendID
        self.guests = guests
        self.seats = seats
        self.quietHours = quietHours
        self.updated = updated
    }

    public var isParty: Bool { Visits.isParty(guests: guests) }
}

/// Something a friend leaves for you: a visit, a gift, a note or a photo.
public struct Mail: Codable, Equatable, Identifiable, Sendable {
    public enum Kind: String, Codable, Sendable { case visit, gift, note, groupPhoto, wanderedIn, projectInvite, chipIn, helpExplore }

    public static let maxNoteLength = 120

    public var id: String
    public var kind: Kind
    public var fromFriendID: String
    public var find: FindKind?
    public var note: String?
    public var created: Date
    /// For projects: the project an invite carries, or the one a chip-in is for, and how many.
    public var project: Project?
    public var projectID: String?
    public var count: Int?
    /// A treat cooked in the kitchen, given in place of a find.
    public var treat: Treat?

    public init(id: String = UUID().uuidString, kind: Kind, fromFriendID: String, find: FindKind? = nil,
                note: String? = nil, created: Date = Date(), project: Project? = nil, projectID: String? = nil, count: Int? = nil,
                treat: Treat? = nil) {
        self.id = id
        self.kind = kind
        self.fromFriendID = fromFriendID
        self.find = find
        self.project = project
        self.projectID = projectID
        self.count = count
        self.treat = treat
        self.note = note.map(FriendRules.cleanNote).flatMap { $0.isEmpty ? nil : $0 }
        self.created = created
    }

    /// Notes go on the corkboard and in the guest book.
    public var pinsToCorkboard: Bool { note != nil }
}

public enum FriendRules {
    /// Notes are short and single-paragraph.
    public static func cleanNote(_ text: String) -> String {
        let flat = text.replacingOccurrences(of: "\n", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return String(flat.prefix(Mail.maxNoteLength))
    }

    /// Shared steps are rounded to the nearest hundred, so friends see a sense of the day, not a reading.
    public static func roundedSteps(_ steps: Int) -> Int { (max(0, steps) + 50) / 100 * 100 }

    /// A gift must be a spare: the shelf always keeps one of each.
    public static func canGift(_ find: FindKind, from shelf: Shelf) -> Bool { shelf.available(of: find) > 0 }

    /// Can I visit this friend now? Not overnight, and their room needs a free seat.
    public static func canVisit(_ friend: Friend, hour: Int) -> Bool {
        Visits.canArrive(guestsNow: friend.status.guests, seats: friend.status.seats, hour: hour,
                         quietHours: friend.status.quietHours)
    }

    /// The corkboard on the wall shows the newest few notes. The guest book keeps them all.
    public static let corkboardSize = 3

    public static func corkboard(_ notes: [Mail]) -> [Mail] {
        Array(notes.filter(\.pinsToCorkboard).sorted { $0.created > $1.created }.prefix(corkboardSize))
    }

    /// Blocking removes everything from that friend, quietly.
    public static func afterBlocking(_ friendID: String, mail: [Mail]) -> [Mail] {
        mail.filter { $0.fromFriendID != friendID }
    }
}

/// While you're away, your cat may wander to a friend's house and come home with a souvenir.
/// She's always home when you open the app.
public enum Wander {
    public static let minimumHoursAway = 4.0
    public static let souvenirs: [FindKind] = [.twig, .shell, .leaf, .flower]

    /// Which friend she visited, if she went out. Deterministic for a given return time, so a refresh doesn't change it.
    public static func trip(hoursAway: Double, allowed: Bool, friendIDs: [String], seed: Int) -> (friendID: String, souvenir: FindKind)? {
        guard allowed, hoursAway >= minimumHoursAway, !friendIDs.isEmpty else { return nil }
        let index = abs(seed) % friendIDs.count
        return (friendIDs.sorted()[index], souvenirs[abs(seed / 7) % souvenirs.count])
    }
}
