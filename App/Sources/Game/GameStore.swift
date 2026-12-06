import Foundation
import Observation
import SwiftData
import WidgetKit
import MeowtownCore

/// A find Mochi just brought back, shown once as a little celebration.
struct NewFind: Identifiable, Equatable {
    let id = UUID()
    let kind: FindKind?   // nil is the goal surprise
    let atSteps: Int
}

/// The app's game state. Reads steps, awards finds, and keeps the saved data in step with the rules in MeowtownCore.
@MainActor
@Observable
final class GameStore {
    private(set) var player: Player?
    private(set) var today = DaySteps(walking: 0, running: 0)
    private(set) var isLoading = false
    private(set) var loadError: String?
    /// Bumped when furniture moves, so views reading saved items redraw.
    private(set) var furnitureVersion = 0
    var pendingFinds: [NewFind] = []
    /// Land your walk just uncovered, shown once.
    var pendingLand: [TownMap.Landmark] = []
    /// Seasonal event finds brought home today, shown on the event card.
    private(set) var todaysEventItems: [EventItem] = []
    /// An event keepsake just earned, celebrated once on Home.
    var pendingKeepsake: EventKeepsake?
    /// A rare or everyday cat just met on a walk, celebrated once on Home.
    var pendingMetCat: CatEntry?
    /// What the cat is doing right now in the room after you pet or treat them: a purr with hearts, or a happy munch.
    var reaction: CatReaction?
    /// Whether the last fish treat earned today's treat-or-play heart.
    @ObservationIgnored private var lastTreatHeart = false
    /// Set when the bond reaches a new level, for a small celebration.
    var levelledUp: Int?
    /// The chance roll for walk encounters, 0 up to 1. Tests and demos can fix it.
    @ObservationIgnored var encounterRoll: () -> Double = { Double.random(in: 0..<1) }
    /// Bumped when event progress changes, so the event card redraws.
    private(set) var eventVersion = 0
    /// The events the app knows about (EventStore). Set at launch; built-in events until then.
    @ObservationIgnored var eventsProvider: @MainActor () -> [GameEvent] = { BuiltInEvents.all }

    @ObservationIgnored let steps: StepSource
    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let calendar: Calendar
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored let notifier: NoticePosting
    /// False while the app is in the background, when finds arrive as notifications instead of a celebration.
    @ObservationIgnored var isInForeground = true
    /// The latest batch of notifications being handed to the system. Tests wait on it.
    @ObservationIgnored private(set) var noticeTask: Task<Void, Never>?

    init(steps: StepSource, context: ModelContext, calendar: Calendar = .current, now: @escaping () -> Date = Date.init,
         notifier: NoticePosting? = nil) {
        self.steps = steps
        self.notifier = notifier ?? RecordingNotifier()
        self.context = context
        self.calendar = calendar
        self.now = now
        self.player = try? context.fetch(FetchDescriptor<Player>()).first
    }

    // MARK: - Derived values for the UI

    var goal: DailyGoal { player?.goal ?? DailyGoal(target: 5_000) }
    var findSchedule: FindSchedule {
        let day = calendar.ordinality(of: .day, in: .era, for: now()) ?? 0
        return FindSchedule.make(goal: goal.target, spreadAcrossGoal: player?.spreadFinds ?? false)
            .withBonus(goal: goal.target, day: day)
    }
    var stepsForFinds: Int { findSteps(walking: today.walking, running: today.running) }
    var nextFind: FindThreshold? { findSchedule.next(after: stepsForFinds) }
    var goalProgress: Double { goal.progress(steps: today.total, metres: today.metres) }
    var goalReached: Bool { goal.isReached(steps: today.total, metres: today.metres) }

    /// Header line with no goal in it: "5,180 steps today".
    var todayLine: String {
        switch goal.measure {
        case .steps: return String(localized: "\(today.total.formatted()) steps today")
        case .wheelchairPushes: return String(localized: "\(today.total.formatted()) pushes today")
        case .distance: return String(localized: "\(goalDone) km today")
        }
    }
    /// Beside a progress bar only: "5,180 of 7,000 steps".
    var goalLine: String { "\(goalDone) of \(GameStore.amount(goal.target, goal.measure))" }

    /// Today's amount in the goal's unit, without the unit name.
    var goalDone: String {
        switch goal.measure {
        case .distance: return (Double(today.metres) / 1_000).formatted(.number.precision(.fractionLength(1)))
        default: return today.total.formatted()
        }
    }

    static func amount(_ value: Int, _ measure: GoalMeasure) -> String {
        switch measure {
        case .steps: return String(localized: "\(value.formatted()) steps")
        case .wheelchairPushes: return String(localized: "\(value.formatted()) pushes")
        case .distance: return String(localized: "\((Double(value) / 1_000).formatted(.number.precision(.fractionLength(0...1)))) km")
        }
    }
    /// Running in the last ten minutes: the zoomies.
    var isRunningNow: Bool {
        guard let lastRunAt else { return false }
        return now().timeIntervalSince(lastRunAt) < 10 * 60
    }
    @ObservationIgnored private var lastRunAt: Date?

    /// What Home shows under the room, besides the walk.
    enum DayState: Equatable { case normal, noSteps, zoomies, goalReached, restDay(streakSafe: Bool) }

    var dayState: DayState {
        guard player != nil else { return .normal }
        if isRunningNow { return .zoomies }
        if goalReached { return .goalReached }
        if today.total == 0 && hour >= 11 && loadError == nil { return .noSteps }
        if hour >= 18 && Double(today.total) < Double(goal.target) * 0.4 {
            // A single quiet day never breaks the streak; two in a row does.
            let yesterday = recentDays(2).first { !calendar.isDate($0.day, inSameDayAs: now()) }
            return .restDay(streakSafe: yesterday?.metGoal ?? true)
        }
        return .normal
    }

    var catName: String { player?.catName ?? String(localized: "Mochi") }

    /// The rooms built so far. Every house starts with the living room; the rest are built from finds.
    var rooms: [RoomKind] { player?.builtRooms ?? [.livingRoom] }

    var totalGuestSeats: Int {
        rooms.reduce(0) { $0 + RoomRecipes.guestSeats(for: $1) } + placedFurniture.reduce(0) { $0 + $1.seats }
    }

    // MARK: - Furniture

    var earnedFurniture: Set<Furniture> { FurnitureRules.earned(by: walkingRecord, keepsakes: keepsakes) }

    /// Keepsakes left by the cats you've met: outfits to wear and things to place in the room.
    var keepsakes: Set<String> { CatCatalogue.keepsakes(fromMet: catsMet) }

    /// Furniture in the living room, in a fixed drawing order.
    var placedFurniture: [Furniture] {
        let descriptor = FetchDescriptor<OwnedItem>(predicate: #Predicate { $0.categoryRaw == "furniture" })
        _ = furnitureVersion
        let placed = Set(((try? context.fetch(descriptor)) ?? []).filter { $0.roomRaw != nil }.compactMap { Furniture(rawValue: $0.itemID) })
        return Furniture.allCases.filter { placed.contains($0) }
    }

    /// Puts an earned item in the living room, or puts it away.
    func toggle(_ item: Furniture) {
        guard earnedFurniture.contains(item) else { return }
        let id = item.rawValue
        let descriptor = FetchDescriptor<OwnedItem>(predicate: #Predicate { $0.itemID == id })
        if let owned = try? context.fetch(descriptor).first {
            owned.roomRaw = owned.roomRaw == nil ? RoomKind.livingRoom.rawValue : nil
        } else {
            let owned = OwnedItem(itemID: id, category: .furniture, source: .earned)
            owned.roomRaw = RoomKind.livingRoom.rawValue
            context.insert(owned)
        }
        save()
        furnitureVersion += 1
        WidgetSync.update(from: self)
    }

    /// Rooms that can still be built, in house order.
    var unbuiltRooms: [RoomKind] { RoomKind.allCases.filter { !rooms.contains($0) } }

    func roomBuild(for kind: RoomKind) -> RoomBuild {
        player?.roomBuilds.first { $0.kind == kind } ?? RoomBuild(kind: kind)
    }

    /// Chips in every find the room still needs. Builds the room when it's complete.
    /// Returns what was used, so the screen can say so.
    @discardableResult
    func chipIn(to kind: RoomKind, amounts: [FindKind: Int]? = nil) -> [FindKind: Int] {
        guard let player, !rooms.contains(kind) else { return [:] }
        var shelf = self.shelf
        var build = roomBuild(for: kind)
        let used = amounts.map { build.chipIn($0, from: &shelf) } ?? build.chipIn(from: &shelf)
        for (find, amount) in used { removeFinds(find, amount) }
        var builds = player.roomBuilds.filter { $0.kind != kind }
        if build.isComplete {
            player.builtRooms = player.builtRooms + [kind]
            Log.game.info("Built the \(kind.rawValue, privacy: .public)")
        } else {
            builds.append(build)
        }
        player.roomBuilds = builds
        save()
        WidgetSync.update(from: self)
        return used
    }

    func setWall(_ wall: WallStyle) {
        player?.wallRaw = wall.rawValue
        save()
        WidgetSync.update(from: self)
    }

    /// Sets or clears your picture. It stays on this phone; friends see your cat, not your photo.
    func setOwnerPhoto(_ data: Data?) {
        player?.ownerPhoto = data
        save()
    }

    func setOwnerName(_ name: String) {
        player?.ownerName = String(name.trimmingCharacters(in: .whitespacesAndNewlines).prefix(30))
        save()
    }

    /// What friends see of you: your cat and what it's doing. Steps only if you turned that on, rounded.
    func profileForFriends() -> Friend? {
        guard let player else { return nil }
        let activity: CatStatus.Activity = mochiPose == .sleeping || hour >= 23 || hour < 6 ? .asleep : .atHome
        var me = Friend(id: "me", name: player.ownerName.isEmpty ? String(localized: "A friend") : player.ownerName,
                        catName: player.catName, coat: player.coat, personality: .curious,
                        status: CatStatus(activity: activity, room: mochiRoom, guests: 0, seats: totalGuestSeats,
                                          quietHours: player.quietHours),
                        stepsShared: player.showStepsToFriends ? today.total : nil)
        me.wall = player.wall
        me.townAreas = TownMap(exploreSteps: player.exploreSteps).areasCleared
        return me
    }

    /// A friend's walks clearing your clouds while their own town has no new land. Comes in whole areas.
    func receiveExploreHelp(areas: Int) {
        guard let player, areas > 0 else { return }
        let explored = player.exploreSteps
        player.exploreSteps = explored + areas * TownMap.stepsPerArea
        pendingLand += TownMap.newlyFound(from: explored, to: player.exploreSteps)
        for cat in EncounterRules.landmarkCats(from: explored, to: player.exploreSteps) { meetCat(cat.id) }
        save()
    }

    func setHelping(_ friendID: String?) {
        player?.helpingFriendID = friendID
        save()
    }

    /// A gift from a friend goes on the shelf.
    func receiveGift(_ kind: FindKind) {
        addFind(kind)
        save()
    }

    /// Gives a find away. Returns false if there is none.
    func giveAway(_ kind: FindKind) -> Bool {
        guard FriendRules.canGift(kind, from: shelf) else { return false }
        removeFinds(kind, 1)
        save()
        return true
    }

    #if DEBUG
    func addFindsForTesting(_ finds: [FindKind: Int]) {
        for (kind, count) in finds { for _ in 0..<count { addFind(kind) } }
        save()
    }
    #endif

    private func removeFinds(_ kind: FindKind, _ amount: Int) {
        let raw = kind.rawValue
        let descriptor = FetchDescriptor<FindStock>(predicate: #Predicate { $0.kindRaw == raw })
        if let stock = try? context.fetch(descriptor).first {
            stock.count = max(0, stock.count - amount)
        }
    }

    private var hour: Int { calendar.component(.hour, from: now()) }
    var isEvening: Bool { hour >= 19 || hour < 6 }

    /// Where Mochi is right now, following her daily rhythm.
    var mochiRoom: RoomKind { DailyRhythm.room(atHour: hour, available: rooms) }

    /// Curled up on the bed in the bedroom; everywhere else the cat lives its day (IdleBehaviour), which includes
    /// walking back to its spot and sleeping there at night.
    var mochiPose: CatPose {
        mochiRoom == .bedroom ? .sleeping : .sitting
    }

    /// Bedtime, 11pm to 6am: the rooms go to moonlight.
    var isNight: Bool { hour >= 23 || hour < 6 }

    /// The hours your cat moves to another room, so it walks out and in at the door.
    var roomChangeHours: [Int] {
        (1..<24).filter { DailyRhythm.room(atHour: $0, available: rooms) != DailyRhythm.room(atHour: $0 - 1, available: rooms) }
    }

    /// The phone's region, for the regional cat. No location is used. `-region XX` overrides it in debug builds.
    var region: String? {
        #if DEBUG
        if let r = DemoOptions.value(after: "-region") { return r }
        #endif
        return Locale.current.region?.identifier
    }

    /// The cats this player can meet; the Collection's total.
    var collectibleCats: [CatEntry] { CatCatalogue.collectible(region: region) }

    var catsMet: Set<String> { Set((player?.catsMetRaw ?? "you").split(separator: ",").map(String.init)) }

    /// Adds a cat to the collection. Friends' cats are met when you add the friend; Biscuit follows you home
    /// the first time you reach your goal.
    func meetCat(_ id: String) {
        guard let player, !catsMet.contains(id) else { return }
        player.catsMetRaw = (Array(catsMet) + [id]).sorted().joined(separator: ",")
        player.catMeetings[id] = now()
        save()
    }

    /// The day you first met a cat, when it was recorded.
    func firstMet(_ id: String) -> Date? { player?.catMeetings[id] }

    /// What sits on the room shelf: what you have now. Once the last one goes into a room, a project or a gift,
    /// it leaves the shelf too (Alvin).
    var shelfKinds: Set<FindKind> {
        let s = shelf
        return Set(FindKind.allCases.filter { s.count(of: $0) > 0 })
    }

    var shelf: Shelf {
        var shelf = Shelf()
        for stock in (try? context.fetch(FetchDescriptor<FindStock>())) ?? [] {
            if let kind = FindKind(rawValue: stock.kindRaw) { shelf.add(kind, count: stock.count) }
        }
        return shelf
    }

    var town: TownMap { TownMap(exploreSteps: player?.exploreSteps ?? 0) }
    /// Buildings finished with friends, standing in your town.
    var builtBuildings: [BuildingKind] { (player?.projects ?? []).filter(\.isFinished).compactMap(\.kind) }

    /// What came home today, for the postcard.
    var todaysFinds: [FindKind] {
        let day = calendar.startOfDay(for: now())
        let descriptor = FetchDescriptor<DayRecord>(predicate: #Predicate { $0.day == day })
        return (try? context.fetch(descriptor).first)?.findKinds ?? []
    }

    /// The day you adopt: Home shows Colin's welcome.
    var isDayOne: Bool {
        guard let player else { return false }
        return calendar.isDate(player.createdAt, inSameDayAs: now())
    }

    // MARK: - Onboarding

    /// Creates the player when onboarding finishes. The goal is suggested from the last two weeks of steps.
    func adopt(catName: String, sex: CatSex, coat: Coat) async {
        let history = (try? await steps.dailyTotals(lastDays: 14)) ?? []
        let goal = DailyGoal.suggested(fromRecentDailyTotals: history)
        let name = catName.trimmingCharacters(in: .whitespacesAndNewlines)
        let newPlayer = Player(catName: name.isEmpty ? String(localized: "Mochi") : name, sex: sex, coat: coat, goal: goal)
        newPlayer.hasFinishedOnboarding = true
        context.insert(newPlayer)
        save()
        player = newPlayer
        await refresh()
    }

    /// Creates a ready-made player for screenshots and simulator testing (`-demoPlayer`).
    /// A brand-new player for screenshots of day one.
    #if DEBUG
    /// For screenshots of the zoomies.
    func pretendRunningNow() { lastRunAt = now() }
    #endif

    func seedDayOneIfNeeded() {
        guard player == nil else { return }
        let fresh = Player(catName: "Mochi", sex: .girl, coat: .calico, goal: DailyGoal(target: 5_000))
        fresh.hasFinishedOnboarding = true
        fresh.createdAt = now()
        context.insert(fresh)
        save()
        player = fresh
    }

    func seedDemoPlayerIfNeeded() {
        guard player == nil else { return }
        let demo = Player(catName: "Mochi", sex: .girl, coat: .calico, goal: DailyGoal(target: 7_000))
        demo.hasFinishedOnboarding = true
        demo.ownerName = "Alvin"   // as on the board: "Alvin's Meowtown", an initial in the header
        demo.createdAt = calendar.date(byAdding: .day, value: -61, to: now()) ?? now()
        demo.exploreSteps = 15_180
        var park = BuildingKind.park.makeProject(id: "demo-park", starter: "me", friends: ["jamie", "sam"])
        park?.record(by: "jamie", kind: .fish, count: 6)
        park?.record(by: "me", kind: .leaf, count: 2)
        var hawker = BuildingKind.hawkerCentre.makeProject(id: "demo-hawker", starter: "jamie",
                                                           friends: ["me", "sam", "priya", "weiling"])
        hawker?.record(by: "priya", kind: .wood, count: 3)
        hawker?.record(by: "me", kind: .stone, count: 2)
        hawker?.record(by: "sam", kind: .fish, count: 12)
        hawker?.record(by: "jamie", kind: .lantern, count: 1)
        var cafe = BuildingKind.cafe.makeProject(id: "demo-cafe", starter: "me", friends: ["priya"])
        cafe?.record(by: "priya", kind: .fish, count: 12)
        cafe?.record(by: "me", kind: .yarn, count: 12)
        demo.projects = [park, hawker, cafe].compactMap { $0 }
        demo.openedProjectsRaw = "demo-cafe"
        demo.wakeAlarm = WakeAlarm(isOn: true, hour: 7, minute: 0, weekdays: [2, 3, 4, 5, 6])
        demo.builtRooms = [.livingRoom, .kitchen, .bedroom]
        var jar = TreatJar()
        jar.add(.fishBiscuit)
        demo.treats = jar
        demo.catsMetRaw = "biscuit,duchess,lulu,mango,pebble,you"
        let oneDay: TimeInterval = 86_400
        demo.catMeetings = ["biscuit": now().addingTimeInterval(-30 * oneDay), "pebble": now().addingTimeInterval(-17 * oneDay),
                            "duchess": now().addingTimeInterval(-9 * oneDay), "mango": now().addingTimeInterval(-12 * oneDay),
                            "lulu": now().addingTimeInterval(-5 * oneDay)]
        let perch = OwnedItem(itemID: Furniture.windowPerch.rawValue, category: .furniture, source: .earned)
        perch.roomRaw = RoomKind.livingRoom.rawValue
        context.insert(perch)
        demo.roomBuilds = [RoomBuild(kind: .bathroom, given: [.wood: 3, .stone: 2, .shell: 1])]
        context.insert(demo)
        for (kind, count) in [(FindKind.fish, 4), (.yarn, 3), (.leaf, 6), (.flower, 3), (.wood, 12), (.stone, 5), (.shell, 4), (.twig, 7), (.goldenBell, 1)] {
            context.insert(FindStock(kind: kind, count: count))
        }
        let today = calendar.startOfDay(for: now())
        let week: [(Int, [FindKind])] = [(8_200, [.fish, .yarn, .flower]), (7_400, [.fish, .yarn, .leaf]), (9_100, [.fish, .yarn, .shell]),
                                         (4_300, [.fish]), (7_240, [.fish, .yarn, .twig]), (11_800, [.fish, .yarn, .goldenBell])]
        for (i, entry) in week.enumerated() {
            guard let day = calendar.date(byAdding: .day, value: -(week.count - i), to: today) else { continue }
            let record = DayRecord(day: day, goalTarget: 7_000)
            record.steps = entry.0
            record.findSteps = entry.0
            record.findKinds = entry.1
            context.insert(record)
        }
        // Today so far: the finds already seen, so screenshots don't open with a celebration.
        let todayRecord = DayRecord(day: today, goalTarget: 7_000)
        todayRecord.steps = 5_180
        todayRecord.findSteps = 5_180
        // Screenshots of later states shouldn't open with a celebration.
        todayRecord.findsAwarded = ProcessInfo.processInfo.arguments.contains("-goalReached") ? [2_000, 5_000, 7_000] : [2_000, 5_000]
        todayRecord.findKinds = [.fish, .yarn]
        context.insert(todayRecord)
        save()
        player = demo
    }

    // MARK: - Walk encounters

    /// Gives today's walk its chance to bring a cat: early-morning, big-day and weekend cats, your region's cat,
    /// and everyday cats in the neighbourhoods you've reached. At most one new cat a day, each certain within a few
    /// qualifying walks (MeowtownCore EncounterRules). Safe to call after every step read.
    func tryWalkEncounters() async {
        guard player != nil else { return }
        let start = calendar.startOfDay(for: now())
        let cutoff = calendar.date(bySettingHour: CatCatalogue.morningBefore, minute: 0, second: 0, of: start) ?? start
        let morning = (try? await steps.stepCount(from: start, to: min(cutoff, now()))) ?? 0
        // Read who's been met after the wait: two refreshes can overlap when the app opens.
        guard let player else { return }
        let candidates = EncounterRules.walkCandidates(met: catsMet, town: town, region: region)
        guard !candidates.isEmpty else { return }
        let reached = goalReached
        let walk = WalkDay(steps: today.total, stepsBeforeMorningCutoff: morning,
                           // A distance or pushes goal still counts as reaching your goal.
                           goal: player.goal.measure == .steps ? player.goalTarget : (reached ? min(player.goalTarget, today.total) : max(player.goalTarget, today.total + 1)),
                           isWeekend: calendar.isDateInWeekend(now()), isFirstGoalDay: false,
                           goalDaysSoFar: goalDaysSoFar())
        var progress = player.encounterProgress
        let met = progress.meet(from: candidates, on: DayKey(now(), calendar: calendar), walk: walk, roll: encounterRoll)
        player.encounterProgress = progress
        save()
        guard let met else { return }
        meetCat(met.id)
        pendingMetCat = met
        Log.game.info("Met \(met.id, privacy: .public) on a walk")
        notifyMetCat(met)
    }

    /// Days with your goal reached, from the day records.
    private func goalDaysSoFar() -> Int {
        let records = (try? context.fetch(FetchDescriptor<DayRecord>())) ?? []
        return records.filter { $0.goalTarget > 0 && $0.steps >= $0.goalTarget }.count
    }

    /// One notification when a cat is met with the app closed, counted like a find notice.
    private func notifyMetCat(_ entry: CatEntry) {
        guard !isInForeground, let player, player.wants(.find) else { return }
        let record = todayRecord(goalTarget: player.goalTarget)
        var budget = NoticeBudget(cap: player.notificationsPerDay, sent: record.noticesSent, nudgeSent: record.nudgeSent)
        guard budget.allows(.find, hour: calendar.component(.hour, from: now())) else { return }
        budget.record(.find)
        record.noticesSent = budget.sent
        save()
        let notifier = notifier
        let title = String(localized: "\(entry.name) joined your walk")
        let body = String(localized: "A new cat for your collection. Open Meowtown to say hello.")
        noticeTask = Task { await notifier.post(id: "cat-\(entry.id)", title: title, body: body) }
    }

    // MARK: - Seasonal events

    /// Today's calendar day for events. `-eventDay YYYY-MM-DD` pretends it's another day (debug builds and UI tests).
    var eventDay: DayKey {
        #if DEBUG
        let args = ProcessInfo.processInfo.arguments
        if let i = args.firstIndex(of: "-eventDay"), args.indices.contains(i + 1), let day = DayKey(args[i + 1]) { return day }
        #endif
        return DayKey(now(), calendar: calendar)
    }

    var activeEvents: [GameEvent] { EventCalendar.active(on: eventDay, in: eventsProvider()) }

    var eventProgress: EventProgress { _ = eventVersion; return player?.eventProgress ?? EventProgress() }

    /// Today's visiting event cat, who drops in on goal days while her event is on.
    var eventVisitorCoat: Coat? {
        guard goalReached, let visitor = activeEvents.first?.visitor else { return nil }
        return Coat(rawValue: visitor.coat)
    }

    /// One notification when an event starts, counted like a find notice: within the daily cap, never overnight,
    /// and only if find notices are on. In the app, the event card says it instead. Each event run is announced once.
    func announceEventIfNeeded() {
        guard let player, let event = activeEvents.first else { return }
        let key = "\(event.id)@\(event.start)"
        let defaults = UserDefaults.standard
        var announced = Set(defaults.stringArray(forKey: "announcedEvents") ?? [])
        guard !announced.contains(key) else { return }
        if isInForeground || !player.wants(.find) {
            announced.insert(key)
            defaults.set(Array(announced), forKey: "announcedEvents")
            return
        }
        let record = todayRecord(goalTarget: player.goalTarget)
        var budget = NoticeBudget(cap: player.notificationsPerDay, sent: record.noticesSent, nudgeSent: record.nudgeSent)
        guard budget.allows(.find, hour: calendar.component(.hour, from: now())) else { return }   // try again later today
        budget.record(.find)
        record.noticesSent = budget.sent
        announced.insert(key)
        defaults.set(Array(announced), forKey: "announcedEvents")
        save()
        let notifier = notifier
        let title = event.name.resolved(for: Locale.preferredLanguages)
        let body = event.blurb.resolved(for: Locale.preferredLanguages)
        noticeTask = Task { await notifier.post(id: "event-\(key)", title: title, body: body) }
    }

    /// Counts today as a goal day for each event that's on, once. Safe to call often: after each step read,
    /// and when new events arrive, so an event that turns up later in the day still counts today's walk.
    func recordEventGoalDayIfReached() {
        guard let player, goalReached else { return }
        let day = eventDay
        var progress = player.eventProgress
        var gained: [EventItem] = []
        var keepsake: EventKeepsake?
        for event in activeEvents {
            let new = progress.recordGoalDay(day, in: event)
            gained += new
            if let k = event.keepsake, new.contains(where: { $0.id == k.id }) {
                keepsake = EventKeepsake(item: k, event: event, goalDays: progress.goalDays(in: event))
            }
        }
        guard progress != player.eventProgress else { return }
        player.eventProgress = progress
        todaysEventItems += gained
        if let keepsake { pendingKeepsake = keepsake }
        eventVersion += 1
        save()
        for item in gained { Log.game.info("Event find: \(item.id, privacy: .public)") }
    }

    #if DEBUG
    /// `-eventGoalDays N`: pretends the N days before today were goal days in the event that's on, so today's goal
    /// can bring the keepsake. UI tests only.
    func pretendEventGoalDays(_ n: Int) {
        guard let player, let event = activeEvents.first else { return }
        var progress = player.eventProgress
        for k in stride(from: n, through: 1, by: -1) { _ = progress.recordGoalDay(eventDay.adding(days: -k), in: event) }
        player.eventProgress = progress
        eventVersion += 1
        save()
    }
    #endif

    // MARK: - Steps

    /// Reads today's steps and awards any finds crossed since the last read. Safe to call often.
    func refresh() async {
        guard let player else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let latest = try await steps.steps(on: now())
            loadError = nil
            apply(latest, for: player)
            recordEventGoalDayIfReached()
            announceEventIfNeeded()
            await tryWalkEncounters()
            WidgetSync.update(from: self)
        } catch {
            loadError = (error as? LocalizedError)?.errorDescription ?? String(localized: "Something went wrong reading your steps.")
            Log.health.error("Refresh failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    func startObserving() {
        steps.startObserving { [weak self] in
            guard let self else { return }
            Task { await self.refresh() }
        }
    }

    private func apply(_ latest: DaySteps, for player: Player) {
        let record = todayRecord(goalTarget: player.goalTarget)
        let oldFindSteps = record.findSteps
        let newFindSteps = findSteps(walking: latest.walking, running: latest.running)
        if latest.running > today.running && today.total > 0 { lastRunAt = now() }
        today = latest

        guard newFindSteps > oldFindSteps || latest.total > record.steps else { return }

        // Bond and play energy grow with new steps.
        let newSteps = max(0, latest.total - record.steps)
        var energy = player.playEnergy
        energy.addSteps(newSteps)
        player.playEnergy = energy

        // Every step also explores the town. Once there's no new land, they can help a friend explore instead.
        let explored = player.exploreSteps
        if TownMap(exploreSteps: explored).isAllExplored, player.helpingFriendID != nil {
            player.helpStepsToSend += newSteps
        } else {
            player.exploreSteps = explored + newSteps
            pendingLand += TownMap.newlyFound(from: explored, to: player.exploreSteps)
            // Each landmark has a resident cat, met the first time you uncover it.
            for cat in EncounterRules.landmarkCats(from: explored, to: player.exploreSteps) { meetCat(cat.id) }
        }

        // Award each threshold once per day.
        var awarded = record.findsAwarded
        var newFinds: [NewFind] = []
        for threshold in findSchedule.crossed(from: oldFindSteps, to: newFindSteps) where !awarded.contains(threshold.steps) {
            awarded.append(threshold.steps)
            let kind = threshold.reward ?? nextSurprise(for: player)
            if threshold.reward == nil { meetCat("biscuit") }
            addFind(kind)
            record.findKinds.append(kind)
            let find = NewFind(kind: threshold.reward, atSteps: threshold.steps)
            pendingFinds.append(find)
            newFinds.append(find)
            Log.game.info("Find at \(threshold.steps): \(kind.rawValue, privacy: .public)")
        }
        record.findsAwarded = awarded
        record.steps = max(record.steps, latest.total)
        record.findSteps = max(record.findSteps, newFindSteps)
        save()
        sendNotices(for: newFinds, record: record, player: player)
    }

    // MARK: - Notifications

    /// Finds and the evening nudge, within the day's cap. Only while the app is in the background:
    /// in the app, the celebration shows instead.
    private func sendNotices(for finds: [NewFind], record: DayRecord, player: Player) {
        guard !isInForeground else { return }
        let hour = calendar.component(.hour, from: now())
        var budget = NoticeBudget(cap: player.notificationsPerDay, sent: record.noticesSent, nudgeSent: record.nudgeSent)
        var outgoing: [(id: String, title: String, body: String)] = []
        let name = player.catName
        let total = record.steps.formatted()

        if !finds.isEmpty, player.wants(.find), budget.allows(.find, hour: hour) {
            budget.record(.find)
            let title: String
            if finds.count > 1 {
                title = String(localized: "\(name) found \(finds.count) things")
            } else if let kind = finds[0].kind {
                title = String(localized: "\(name) found \(kind.withArticle)")
            } else {
                title = String(localized: "\(name) brought you a surprise")
            }
            outgoing.append(("find-\(record.day.timeIntervalSince1970)-\(finds[0].atSteps)", title,
                             String(localized: "\(total) steps so far today. Open Meowtown to see it on the shelf.")))
        }

        if player.wants(.eveningNudge), budget.allows(.eveningNudge, hour: hour),
           EveningNudge.shouldNudge(steps: record.steps, goal: record.goalTarget, hour: hour) {
            budget.record(.eveningNudge)
            let left = (record.goalTarget - record.steps).formatted()
            outgoing.append(("nudge-\(record.day.timeIntervalSince1970)", String(localized: "Nearly there"),
                             String(localized: "\(left) more steps and \(name) brings home today's surprise.")))
        }

        guard !outgoing.isEmpty else { return }
        record.noticesSent = budget.sent
        record.nudgeSent = budget.nudgeSent
        save()
        let notifier = notifier
        noticeTask = Task {
            for notice in outgoing { await notifier.post(id: notice.id, title: notice.title, body: notice.body) }
        }
    }

    /// One notification about friends (a visit, a gift, a note), within the same daily cap and quiet hours.
    func notifyVisit(title: String, body: String) {
        guard !isInForeground, let player, player.wants(.visit) else { return }
        let record = todayRecord(goalTarget: player.goalTarget)
        var budget = NoticeBudget(cap: player.notificationsPerDay, sent: record.noticesSent, nudgeSent: record.nudgeSent)
        guard budget.allows(.visit, hour: calendar.component(.hour, from: now())) else { return }
        budget.record(.visit)
        record.noticesSent = budget.sent
        save()
        let notifier = notifier
        let id = "visit-\(now().timeIntervalSince1970)"
        noticeTask = Task { await notifier.post(id: id, title: title, body: body) }
    }

    func setNotice(_ kind: NoticeKind, on: Bool) {
        guard let player else { return }
        switch kind {
        case .find: player.notifyFinds = on
        case .visit: player.notifyVisits = on
        case .eveningNudge: player.notifyNudge = on
        }
        save()
    }

    /// Saves the wake-up alarm and schedules it with the system. Returns a friendly message if it couldn't be set.
    func setWakeAlarm(_ alarm: WakeAlarm) async -> String? {
        guard let player else { return nil }
        guard #available(iOS 26.0, *) else { return nil }
        do {
            let id = try await WakeAlarmScheduler.apply(alarm, catName: player.catName, coatRaw: player.coatRaw,
                                                        replacing: player.wakeAlarmID)
            player.wakeAlarm = alarm
            player.wakeAlarmID = id
            save()
            return nil
        } catch {
            var off = alarm
            off.isOn = false
            player.wakeAlarm = off
            player.wakeAlarmID = nil
            save()
            Log.app.error("Alarm not set: \(error.localizedDescription, privacy: .public)")
            return (error as? LocalizedError)?.errorDescription ?? String(localized: "The alarm couldn't be set. Please try again.")
        }
    }

    func setPurrHaptics(_ on: Bool) {
        player?.purrHaptics = on
        save()
    }

    /// The goal surprise. Deterministic per day so a refresh never changes it.
    /// The player's next goal surprise. Counted per player, not by date, so every kind comes round whichever days you walk.
    private func nextSurprise(for player: Player) -> FindKind {
        let offset = Int(player.createdAt.timeIntervalSince1970 / 86_400) % 97
        let kind = SurpriseRules.surprise(number: player.surpriseCount, offset: offset, found: town.foundLandmarks)
        player.surpriseCount += 1
        return kind
    }

    private func addFind(_ kind: FindKind) {
        let raw = kind.rawValue
        let descriptor = FetchDescriptor<FindStock>(predicate: #Predicate { $0.kindRaw == raw })
        if let stock = try? context.fetch(descriptor).first {
            stock.count += 1
        } else {
            context.insert(FindStock(kind: kind, count: 1))
        }
    }

    private func todayRecord(goalTarget: Int) -> DayRecord {
        let day = calendar.startOfDay(for: now())
        let descriptor = FetchDescriptor<DayRecord>(predicate: #Predicate { $0.day == day })
        if let existing = try? context.fetch(descriptor).first { return existing }
        let record = DayRecord(day: day, goalTarget: goalTarget)
        context.insert(record)
        return record
    }

    /// The first day a find of this kind came home, if it's in the saved days.
    func firstFound(_ kind: FindKind) -> Date? {
        let descriptor = FetchDescriptor<DayRecord>(sortBy: [SortDescriptor(\.day)])
        return ((try? context.fetch(descriptor)) ?? []).first { $0.findKinds.contains(kind) }?.day
    }

    /// Recent days, newest last, for history and streaks.
    func recentDays(_ count: Int) -> [DayRecord] {
        var descriptor = FetchDescriptor<DayRecord>(sortBy: [SortDescriptor(\.day, order: .reverse)])
        descriptor.fetchLimit = count
        return ((try? context.fetch(descriptor)) ?? []).reversed()
    }

    var streak: Int { Streak.current(daysMetGoal: recentDays(60).map(\.metGoal)) }

    // MARK: - Mochi

    /// Brings saved data written by an older version up to date. Runs at every launch and does nothing once done.
    /// The bond moved from points to hearts in build 122, and that update forgot to carry the old points over, so
    /// bonds went back to level 1 (Alvin). Old points now become hearts at the same level and the same share of the
    /// way to the next, added to any hearts earned since.
    func upgradeSavedData() {
        guard let player, player.bondPoints > 0 else { return }
        let carried = Bond.fromLegacyPoints(player.bondPoints).points
        Log.game.info("Carrying over the old bond: \(player.bondPoints) points as \(carried) hearts")
        player.bondHearts += carried
        player.bondPoints = 0
        save()
    }

    /// Earns one of today's three hearts (CareDay) if it isn't earned yet. Returns whether it was new.
    @discardableResult
    private func earn(_ heart: CareDay.Heart) -> Bool {
        guard let player else { return false }
        var care = player.careDay
        guard care.earn(heart, on: DayKey(now(), calendar: calendar)) else { return false }
        player.careDay = care
        var bond = player.bond
        let before = bond.level
        bond.add(1)
        player.bond = bond
        if bond.level > before { levelledUp = bond.level }
        save()
        return true
    }

    /// Which of today's hearts are earned.
    func hasHeart(_ heart: CareDay.Heart) -> Bool {
        player?.careDay.has(heart, on: DayKey(now(), calendar: calendar)) ?? false
    }

    var heartsToday: Int { player?.careDay.hearts(on: DayKey(now(), calendar: calendar)) ?? 0 }

    /// Little thoughts your cat has now and then in the room, drawn from the day so far (Alvin: more to watch).
    /// Short, in the cat's own voice, and never about how much you walked or didn't.
    var thoughts: [String] {
        var list: [String] = []
        if let next = nextFind {
            let left = max(0, next.steps - stepsForFinds)
            let what = next.reward?.localizedName.lowercased() ?? String(localized: "a surprise")
            if left <= 1_500 { list.append(String(localized: "\(what.capitalized) soon?")) }
        } else {
            list.append(String(localized: "What a walk!"))
        }
        if isEvening { list.append(String(localized: "Sleepy...")) } else { list.append(String(localized: "Sunny spot...")) }
        if shelfKinds.contains(.yarn) { list.append(String(localized: "That yarn is mine.")) }
        if shelfKinds.contains(.fish) { list.append(String(localized: "Is that fish for me?")) }
        if rooms.contains(.kitchen) { list.append(String(localized: "Something smells nice.")) }
        if !hasHeart(.pet) { list.append(String(localized: "Head rub?")) }
        if isRunningNow { list.append(String(localized: "Zoomies!")) }
        list.append(String(localized: "Where shall we walk?"))
        list.append(String(localized: "Is that a bird?"))
        return list
    }

    /// Shows a reaction in the room, then clears it so the scene goes back to its slow idle pace.
    private func react(_ kind: CatReaction.Kind, gain: Int = 0) {
        let shown = CatReaction(kind: kind, at: now(), bondGain: gain)
        reaction = shown
        Task { @MainActor [weak self] in
            try? await Task.sleep(for: .seconds(CatReaction.duration))
            if self?.reaction == shown { self?.reaction = nil }
        }
    }

    /// A pet: always a purr; the first one each day earns today's pet heart. Returns whether it did.
    @discardableResult
    func cuddle() -> Bool {
        guard player != nil else { return false }
        let new = earn(.pet)
        react(.purr, gain: new ? 1 : 0)
        return new
    }

    /// Steps to walk before the next play is ready, or nil when your cat can play now.
    var stepsToNextPlay: Int? { player?.playEnergy.stepsToNextPlay }

    /// Uses one play. Returns false when Mochi is out of play energy.
    func play() -> Bool {
        guard let player else { return false }
        var energy = player.playEnergy
        guard energy.play() else { return false }
        player.playEnergy = energy
        earn(.play)
        save()
        return true
    }

    // MARK: - Kitchen

    var treats: TreatJar { player?.treats ?? TreatJar() }
    var hasKitchen: Bool { rooms.contains(.kitchen) }

    /// Cooks one treat from finds. Needs the kitchen.
    @discardableResult
    func cook(_ treat: Treat) -> Bool {
        guard let player, hasKitchen else { return false }
        var shelf = self.shelf
        guard treat.cook(from: &shelf) else { return false }
        for (find, amount) in treat.recipe { removeFinds(find, amount) }
        var jar = player.treats
        jar.add(treat)
        player.treats = jar
        save()
        return true
    }

    /// Takes a treat out of the jar to give to a friend.
    func giveAway(_ treat: Treat) -> Bool {
        guard let player else { return false }
        var jar = player.treats
        guard jar.take(treat) else { return false }
        player.treats = jar
        save()
        return true
    }

    func receiveTreat(_ treat: Treat) {
        guard let player else { return }
        var jar = player.treats
        jar.add(treat)
        player.treats = jar
        save()
    }

    /// What your cat got from the Treat button, if anything.
    enum TreatGiven: Equatable { case treat(Treat), fish }

    /// Gives your cat a treat from the jar, or a fish if the jar is empty.
    func giveTreat() -> TreatGiven? {
        guard let player else { return nil }
        var jar = player.treats
        if let first = jar.first, jar.take(first) {
            player.treats = jar
            let new = earn(.treat)
            save()
            react(.munch, gain: new ? 1 : 0)
            return .treat(first)
        }
        guard treat() else { return nil }
        react(.munch, gain: lastTreatHeart ? 1 : 0)
        return .fish
    }

    /// Gives Mochi a treat: one fish. Returns false when there is no fish.
    func treat() -> Bool {
        guard let player else { return false }
        let raw = FindKind.fish.rawValue
        let descriptor = FetchDescriptor<FindStock>(predicate: #Predicate { $0.kindRaw == raw })
        guard let stock = try? context.fetch(descriptor).first, stock.count > 0 else { return false }
        stock.count -= 1
        lastTreatHeart = earn(.treat)
        save()
        return true
    }

    // MARK: - Outfits

    var walkingRecord: WalkingRecord {
        let days = recentDays(400)
        let month = { (d: Date) in self.calendar.component(.month, from: d) }
        var best = 0
        var run = 0
        var misses = 0
        for day in days {
            if day.metGoal { run += 1; misses = 0; best = max(best, run) } else {
                misses += 1
                if misses >= 2 { run = 0 }
            }
        }
        return WalkingRecord(dailySteps: days.map(\.steps), bestStreak: best,
                             walkedInDecember: days.contains { month($0.day) == 12 && $0.steps > 0 })
    }

    var earnedOutfits: Set<Outfit> { OutfitRules.earned(by: walkingRecord, keepsakes: keepsakes) }

    /// Puts an outfit on, or takes it off if it's already worn. Only earned outfits can be worn.
    func toggle(_ outfit: Outfit) {
        guard let player, earnedOutfits.contains(outfit) else { return }
        switch outfit.slot {
        case .head: player.wornHatRaw = player.wornHatRaw == outfit.rawValue ? nil : outfit.rawValue
        case .neck: player.wornNeckRaw = player.wornNeckRaw == outfit.rawValue ? nil : outfit.rawValue
        }
        save()
        WidgetSync.update(from: self)
    }

    // MARK: - Settings and deletion

    func setWalkActivity(_ on: Bool) {
        player?.walkActivityEnabled = on
        save()
        WidgetSync.update(from: self)
    }

    func setNotificationsPerDay(_ count: Int) {
        player?.notificationsPerDay = count
        save()
    }

    func setPrivacy(showSteps: Bool? = nil, friendsCanVisit: Bool? = nil, mochiCanWander: Bool? = nil, quietHours: Bool? = nil) {
        guard let player else { return }
        if let showSteps { player.showStepsToFriends = showSteps }
        if let friendsCanVisit { player.friendsCanVisit = friendsCanVisit }
        if let mochiCanWander { player.mochiCanWander = mochiCanWander }
        if let quietHours { player.quietHours = quietHours }
        save()
    }

    func updateGoal(_ goal: DailyGoal, spreadFinds: Bool) {
        player?.goal = goal
        player?.spreadFinds = spreadFinds
        save()
    }

    /// Removes everything saved on this phone. Used by "Delete account and data".
    func deleteEverything() {
        if #available(iOS 26.0, *), let id = player?.wakeAlarmID, let uuid = UUID(uuidString: id) {
            WakeAlarmScheduler.cancel(uuid)
        }
        do {
            try context.delete(model: DayRecord.self)
            try context.delete(model: FindStock.self)
            try context.delete(model: OwnedItem.self)
            try context.delete(model: FriendItem.self)
            try context.delete(model: MailItem.self)
            try context.delete(model: Player.self)
            try context.save()
        } catch {
            Log.data.error("Delete failed: \(error.localizedDescription, privacy: .public)")
        }
        player = nil
        today = DaySteps(walking: 0, running: 0)
        WidgetSync.endAll()
        SnapshotStore.clear()
        WidgetCenter.shared.reloadAllTimelines()
        pendingFinds = []
    }

    private func save() {
        do { try context.save() } catch {
            Log.data.error("Save failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}

/// A keepsake just earned, with what the celebration shows.
struct EventKeepsake: Identifiable, Equatable {
    var item: EventItem
    var event: GameEvent
    var goalDays: Int
    var id: String { item.id }
}
