import Foundation
import SwiftData
import MeowtownCore

/// Version 1 of what's saved on the phone. Add a new version and a migration stage for any change.
enum MeowtownSchemaV1: VersionedSchema {
    static var versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] {
        [Player.self, FindStock.self, OwnedItem.self, DayRecord.self, FriendItem.self, MailItem.self]
    }

    /// The player and their cat. There is only ever one.
    @Model
    final class Player {
        var createdAt: Date
        var catName: String
        var sexRaw: String
        var coatRaw: String
        var goalTarget: Int
        var goalMeasureRaw: String
        var spreadFinds: Bool
        var bondPoints: Int
        var playEnergyData: Data
        var hasFinishedOnboarding: Bool
        var notificationsPerDay: Int
        var wornHatRaw: String?
        var wornNeckRaw: String?
        var showStepsToFriends: Bool
        var friendsCanVisit: Bool
        var mochiCanWander: Bool
        var quietHours: Bool
        var catsMetRaw: String
        var walkActivityEnabled: Bool
        var notifyFinds: Bool = true
        var notifyVisits: Bool = true
        var notifyNudge: Bool = true
        var purrHaptics: Bool = true
        var wakeAlarmData: Data = Data()
        var wakeAlarmID: String?
        var ownerName: String = ""
        /// Your own picture, chosen from Photos, small and kept on this phone only. Nil shows your initial.
        @Attribute(.externalStorage) var ownerPhoto: Data? = nil
        var lastOpenedAt: Date?
        var wallRaw: String = "cream"
        var exploreSteps: Int = 0
        var projectsData: Data = Data()
        var openedProjectsRaw: String = ""
        var helpingFriendID: String?
        var helpStepsToSend: Int = 0
        var builtRoomsRaw: String = "livingRoom"
        var roomBuildsData: Data = Data()
        var treatsData: Data = Data()
        /// When you first met each cat, by catalogue id, for the cat's page.
        var catMeetingsData: Data = Data()
        /// How many goal surprises this player has had, so the surprise doesn't depend on which days they walk.
        var surpriseCount: Int = 0
        /// Seasonal event finds you own and goal days counted per event (MeowtownCore EventProgress).
        var eventProgressData: Data = Data()
        /// Walks that didn't bring each rare cat yet (MeowtownCore EncounterProgress).
        var encounterProgressData: Data = Data()
        /// Today's pets, from an earlier bond design. No longer read.
        var cuddleData: Data = Data()
        /// From an earlier bond design. No longer read.
        var bondDayData: Data = Data()
        /// Bond hearts earned so far: up to three a day (CareDay). Replaces bondPoints, which counted differently.
        var bondHearts: Int = 0
        /// Which of today's three hearts are earned (CareDay).
        var careDayData: Data = Data()

        init(catName: String, sex: CatSex, coat: Coat, goal: DailyGoal) {
            self.createdAt = Date()
            self.catName = catName
            self.sexRaw = sex.rawValue
            self.coatRaw = coat.rawValue
            self.goalTarget = goal.target
            self.goalMeasureRaw = goal.measure.rawValue
            self.spreadFinds = false
            self.bondPoints = 0
            self.playEnergyData = (try? JSONEncoder().encode(PlayEnergy())) ?? Data()
            self.hasFinishedOnboarding = false
            self.notificationsPerDay = 3
            self.wornHatRaw = nil
            self.wornNeckRaw = Outfit.bellCollar.rawValue
            self.showStepsToFriends = false
            self.friendsCanVisit = true
            self.mochiCanWander = true
            self.quietHours = true
            self.catsMetRaw = "you"
            self.walkActivityEnabled = true
            self.notifyFinds = true
            self.notifyVisits = true
            self.notifyNudge = true
            self.purrHaptics = true
            self.wakeAlarmData = Data()
            self.wakeAlarmID = nil
            self.ownerName = ""
            self.builtRoomsRaw = RoomKind.livingRoom.rawValue
            self.roomBuildsData = Data()
        }
    }

    /// How many of each find the player has. The shelf keeps one of each.
    @Model
    final class FindStock {
        @Attribute(.unique) var kindRaw: String
        var count: Int

        init(kind: FindKind, count: Int) {
            self.kindRaw = kind.rawValue
            self.count = count
        }
    }

    /// Outfits, furniture, room themes. `sourceRaw` says how it was got: earned, gift, purchase or club.
    @Model
    final class OwnedItem {
        @Attribute(.unique) var itemID: String
        var categoryRaw: String
        var sourceRaw: String
        var acquiredAt: Date
        /// For furniture: the room it's placed in, and where. Nil when put away.
        var roomRaw: String?
        var x: Double
        var y: Double

        init(itemID: String, category: ItemCategory, source: ItemSource) {
            self.itemID = itemID
            self.categoryRaw = category.rawValue
            self.sourceRaw = source.rawValue
            self.acquiredAt = Date()
            self.roomRaw = nil
            self.x = 0
            self.y = 0
        }
    }

    /// One day of walking. Steps are stored only on this phone.
    @Model
    final class DayRecord {
        @Attribute(.unique) var day: Date
        var steps: Int
        var findSteps: Int
        var goalTarget: Int
        var findsAwardedRaw: String
        var findKindsRaw: String
        var noticesSent: Int = 0
        var nudgeSent: Bool = false

        init(day: Date, goalTarget: Int) {
            self.day = day
            self.steps = 0
            self.findSteps = 0
            self.goalTarget = goalTarget
            self.findsAwardedRaw = ""
            self.findKindsRaw = ""
            self.noticesSent = 0
            self.nudgeSent = false
        }

        var metGoal: Bool { steps >= goalTarget }
    }

    /// A friend, kept locally so their cat can be drawn offline. Blocked friends stay here so their invites are ignored.
    @Model
    final class FriendItem {
        @Attribute(.unique) var friendID: String
        var data: Data
        var isBlocked: Bool = false
        var addedAt: Date

        init(friendID: String, data: Data) {
            self.friendID = friendID
            self.data = data
            self.isBlocked = false
            self.addedAt = Date()
        }
    }

    /// Mail from friends (inbox, kept for the guest book and activity) and mail to friends (outbox, sent when online).
    @Model
    final class MailItem {
        @Attribute(.unique) var mailID: String
        var data: Data
        var isOutgoing: Bool
        var toFriendID: String?
        var isSent: Bool = false
        var isRead: Bool = false

        init(mailID: String, data: Data, isOutgoing: Bool, toFriendID: String? = nil) {
            self.mailID = mailID
            self.data = data
            self.isOutgoing = isOutgoing
            self.toFriendID = toFriendID
            self.isSent = false
            self.isRead = false
        }
    }
}

enum ItemCategory: String, Codable, Sendable {
    case outfit, furniture, roomTheme
}

typealias Player = MeowtownSchemaV1.Player
typealias FindStock = MeowtownSchemaV1.FindStock
typealias OwnedItem = MeowtownSchemaV1.OwnedItem
typealias DayRecord = MeowtownSchemaV1.DayRecord
typealias FriendItem = MeowtownSchemaV1.FriendItem
typealias MailItem = MeowtownSchemaV1.MailItem

enum MeowtownMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [MeowtownSchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}

extension Player {
    var projects: [Project] {
        get { (try? JSONDecoder().decode([Project].self, from: projectsData)) ?? [] }
        set { projectsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var wall: WallStyle { WallStyle(rawValue: wallRaw) ?? .cream }

    /// Rooms built so far, in house order. Every house starts with the living room.
    var builtRooms: [RoomKind] {
        get {
            let raw = Set(builtRoomsRaw.split(separator: ",").map(String.init))
            let rooms = RoomKind.allCases.filter { raw.contains($0.rawValue) }
            return rooms.contains(.livingRoom) ? rooms : [.livingRoom] + rooms
        }
        set { builtRoomsRaw = newValue.map(\.rawValue).joined(separator: ",") }
    }

    /// Rooms in progress, with what has been chipped in so far.
    var roomBuilds: [RoomBuild] {
        get { (try? JSONDecoder().decode([RoomBuild].self, from: roomBuildsData)) ?? [] }
        set { roomBuildsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var catMeetings: [String: Date] {
        get { (try? JSONDecoder().decode([String: Date].self, from: catMeetingsData)) ?? [:] }
        set { catMeetingsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var treats: TreatJar {
        get { (try? JSONDecoder().decode(TreatJar.self, from: treatsData)) ?? TreatJar() }
        set { treatsData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    var wakeAlarm: WakeAlarm {
        get { (try? JSONDecoder().decode(WakeAlarm.self, from: wakeAlarmData)) ?? WakeAlarm() }
        set { wakeAlarmData = (try? JSONEncoder().encode(newValue)) ?? Data() }
    }

    func wants(_ kind: NoticeKind) -> Bool {
        switch kind {
        case .find: return notifyFinds
        case .visit: return notifyVisits
        case .eveningNudge: return notifyNudge
        }
    }

    var wornHat: Outfit? { wornHatRaw.flatMap(Outfit.init(rawValue:)) }
    var wornNeck: Outfit? { wornNeckRaw.flatMap(Outfit.init(rawValue:)) }
    var outfitsWorn: [Outfit] { [wornHat, wornNeck].compactMap { $0 } }
    var sex: CatSex { CatSex(rawValue: sexRaw) ?? .ratherNotSay }
    var coat: Coat { Coat(rawValue: coatRaw) ?? .calico }
    var goal: DailyGoal {
        get { DailyGoal(target: goalTarget, measure: GoalMeasure(rawValue: goalMeasureRaw) ?? .steps) }
        set { goalTarget = newValue.target; goalMeasureRaw = newValue.measure.rawValue }
    }
    var bond: Bond {
        get { Bond(points: bondHearts) }
        set { bondHearts = newValue.points }
    }
    var playEnergy: PlayEnergy {
        get { (try? JSONDecoder().decode(PlayEnergy.self, from: playEnergyData)) ?? PlayEnergy() }
        set { playEnergyData = (try? JSONEncoder().encode(newValue)) ?? playEnergyData }
    }
    var encounterProgress: EncounterProgress {
        get { (try? JSONDecoder().decode(EncounterProgress.self, from: encounterProgressData)) ?? EncounterProgress() }
        set { encounterProgressData = (try? JSONEncoder().encode(newValue)) ?? encounterProgressData }
    }
    var careDay: CareDay {
        get { (try? JSONDecoder().decode(CareDay.self, from: careDayData)) ?? CareDay() }
        set { careDayData = (try? JSONEncoder().encode(newValue)) ?? careDayData }
    }
    var eventProgress: EventProgress {
        get { (try? JSONDecoder().decode(EventProgress.self, from: eventProgressData)) ?? EventProgress() }
        set { eventProgressData = (try? JSONEncoder().encode(newValue)) ?? eventProgressData }
    }
}

extension DayRecord {
    var findKinds: [FindKind] {
        get { findKindsRaw.split(separator: ",").compactMap { FindKind(rawValue: String($0)) } }
        set { findKindsRaw = newValue.map(\.rawValue).joined(separator: ",") }
    }
    var findsAwarded: [Int] {
        get { findsAwardedRaw.split(separator: ",").compactMap { Int($0) } }
        set { findsAwardedRaw = newValue.map(String.init).joined(separator: ",") }
    }
}

/// Builds the on-device store. Health data never goes to iCloud, so this store is local only.
enum Persistence {
    static func makeContainer(inMemory: Bool = false) throws -> ModelContainer {
        let schema = Schema(versionedSchema: MeowtownSchemaV1.self)
        let config: ModelConfiguration
        if inMemory {
            config = ModelConfiguration("Meowtown", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        } else {
            // On a fresh install the Application Support folder doesn't exist yet; create it first.
            let folder = URL.applicationSupportDirectory
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            config = ModelConfiguration("Meowtown", schema: schema, url: folder.appending(path: "Meowtown.store"), cloudKitDatabase: .none)
        }
        return try ModelContainer(for: schema, migrationPlan: MeowtownMigrationPlan.self, configurations: [config])
    }
}

extension FriendItem {
    var friend: Friend? {
        get { try? JSONDecoder().decode(Friend.self, from: data) }
    }
    func update(_ friend: Friend) { data = (try? JSONEncoder().encode(friend)) ?? data }
}

extension MailItem {
    var mail: Mail? { try? JSONDecoder().decode(Mail.self, from: data) }
}
