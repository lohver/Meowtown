import XCTest
import SwiftData
import MeowtownCore
@testable import Meowtown

@MainActor
final class GameStoreTests: XCTestCase {
    private func makeStore(today: DaySteps = DaySteps(walking: 0, running: 0)) throws -> (GameStore, DemoStepSource) {
        let container = try Persistence.makeContainer(inMemory: true)
        let source = DemoStepSource(today: today, history: [6_400, 6_600, 6_500])
        let store = GameStore(steps: source, context: ModelContext(container))
        return (store, source)
    }

    func testAdoptSuggestsGoalFromHistory() async throws {
        let (store, _) = try makeStore()
        await store.adopt(catName: "  Pepper ", sex: .girl, coat: .black)
        XCTAssertEqual(store.player?.catName, "Pepper")
        XCTAssertEqual(store.goal.target, 6_500)
        XCTAssertEqual(store.player?.hasFinishedOnboarding, true)
    }

    func testEmptyNameBecomesMochi() async throws {
        let (store, _) = try makeStore()
        await store.adopt(catName: "   ", sex: .ratherNotSay, coat: .calico)
        XCTAssertEqual(store.player?.catName, "Mochi")
    }

    func testFindsAwardedOncePerThreshold() async throws {
        let (store, source) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)

        source.today = DaySteps(walking: 2_100, running: 0)
        await store.refresh()
        XCTAssertEqual(store.shelf.count(of: .fish), 1)
        XCTAssertEqual(store.pendingFinds.count, 1)

        // A second refresh at the same steps must not award again.
        await store.refresh()
        XCTAssertEqual(store.shelf.count(of: .fish), 1)

        source.today = DaySteps(walking: 7_100, running: 0)
        await store.refresh()
        XCTAssertEqual(store.shelf.count(of: .yarn), 1)
        XCTAssertNil(store.nextFind)
        XCTAssertEqual(store.pendingFinds.count, 3)
    }

    func testRunningCountsDoubleForFinds() async throws {
        let (store, source) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .boy, coat: .ginger)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)
        source.today = DaySteps(walking: 1_000, running: 600)
        await store.refresh()
        XCTAssertEqual(store.stepsForFinds, 2_200)
        XCTAssertEqual(store.shelf.count(of: .fish), 1)
        XCTAssertLessThan(store.goalProgress, 0.25)
    }

    func testPlayUsesEnergyAndCuddlesGrowBond() async throws {
        let (store, _) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        XCTAssertTrue(store.play())
        XCTAssertTrue(store.play())
        XCTAssertTrue(store.play())
        XCTAssertFalse(store.play())
        // Playing earned today's play heart; the first pet earns the pet heart, and more add nothing.
        let before = store.player?.bondHearts ?? 0
        XCTAssertTrue(store.cuddle())
        XCTAssertEqual(store.player?.bondHearts, before + 1)
        XCTAssertEqual(store.reaction?.kind, .purr)
        for _ in 0..<10 { XCTAssertFalse(store.cuddle()) }
        XCTAssertEqual(store.player?.bondHearts, before + 1)
        XCTAssertTrue(store.hasHeart(.pet))
        XCTAssertTrue(store.hasHeart(.play))
        XCTAssertFalse(store.hasHeart(.treat))
        XCTAssertEqual(store.stepsToNextPlay, 1_000)
    }

    func testUpdatingKeepsTheBond() async throws {
        // Build 122 moved the bond to hearts without carrying the old points over (Alvin's bond went to level 1).
        let (store, _) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.player?.bondPoints = 650   // level 4 under the old points
        store.player?.bondHearts = 2     // earned since the update
        store.upgradeSavedData()
        XCTAssertEqual(store.player?.bond.level, 4)
        XCTAssertEqual(store.player?.bondPoints, 0)
        let hearts = store.player?.bondHearts
        store.upgradeSavedData()
        XCTAssertEqual(store.player?.bondHearts, hearts, "Only once")
    }

    func testDeleteEverything() async throws {
        let (store, source) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        source.today = DaySteps(walking: 3_000, running: 0)
        await store.refresh()
        store.deleteEverything()
        XCTAssertNil(store.player)
        XCTAssertEqual(store.shelf.count(of: .fish), 0)
        XCTAssertTrue(store.recentDays(10).isEmpty)
    }

    // MARK: - Notifications

    private func makeNoticeStore(hour: Int) throws -> (GameStore, DemoStepSource, RecordingNotifier) {
        let container = try Persistence.makeContainer(inMemory: true)
        let source = DemoStepSource(today: DaySteps(walking: 0, running: 0), history: [7_000])
        let notifier = RecordingNotifier()
        let clock = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        let store = GameStore(steps: source, context: ModelContext(container), now: { clock }, notifier: notifier)
        return (store, source, notifier)
    }

    func testFindNotificationOnlyInBackground() async throws {
        let (store, source, notifier) = try makeNoticeStore(hour: 10)
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)

        source.today = DaySteps(walking: 2_100, running: 0)
        await store.refresh()
        await store.noticeTask?.value
        XCTAssertTrue(notifier.sent.isEmpty, "In the app, the celebration shows instead")

        store.isInForeground = false
        source.today = DaySteps(walking: 5_200, running: 0)
        await store.refresh()
        await store.noticeTask?.value
        XCTAssertEqual(notifier.sent.count, 1)
        XCTAssertEqual(notifier.sent.first?.title, "Mochi found a ball of yarn")
    }

    func testDailyCapIsRespected() async throws {
        let (store, source, notifier) = try makeNoticeStore(hour: 10)
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)
        store.setNotificationsPerDay(1)
        store.isInForeground = false

        source.today = DaySteps(walking: 2_100, running: 0)
        await store.refresh()
        await store.noticeTask?.value
        source.today = DaySteps(walking: 5_200, running: 0)
        await store.refresh()
        await store.noticeTask?.value
        XCTAssertEqual(notifier.sent.count, 1)
    }

    func testFindsCanBeTurnedOff() async throws {
        let (store, source, notifier) = try makeNoticeStore(hour: 10)
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.setNotice(.find, on: false)
        store.isInForeground = false
        source.today = DaySteps(walking: 2_100, running: 0)
        await store.refresh()
        await store.noticeTask?.value
        XCTAssertTrue(notifier.sent.isEmpty)
    }

    func testOneEveningNudgeWhenClose() async throws {
        let (store, source, notifier) = try makeNoticeStore(hour: 19)
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)
        store.setNotice(.find, on: false)
        store.isInForeground = false

        source.today = DaySteps(walking: 5_100, running: 0)
        await store.refresh()
        await store.noticeTask?.value
        source.today = DaySteps(walking: 5_600, running: 0)
        await store.refresh()
        await store.noticeTask?.value
        XCTAssertEqual(notifier.sent.map(\.title), ["Nearly there"])
    }

    // MARK: - Rooms

    func testNewPlayerStartsWithTheLivingRoom() async throws {
        let (store, _) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        XCTAssertEqual(store.rooms, [.livingRoom])
        XCTAssertEqual(store.totalGuestSeats, 3)
        XCTAssertEqual(store.mochiRoom, .livingRoom)
    }

    func testChippingInBuildsTheKitchen() async throws {
        let (store, _) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.addFindsForTesting([.fish: 5, .yarn: 3])
        store.chipIn(to: .kitchen)
        XCTAssertTrue(store.rooms.contains(.kitchen))
        XCTAssertEqual(store.shelf.count(of: .fish), 1, "The shelf keeps one of each")
        XCTAssertEqual(store.totalGuestSeats, 4)
    }

    func testBiscuitFollowsYouHomeOnYourFirstGoal() async throws {
        let (store, source) = try makeStore()
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)
        XCTAssertFalse(store.catsMet.contains("biscuit"))
        source.today = DaySteps(walking: 7_100, running: 0)
        await store.refresh()
        XCTAssertTrue(store.catsMet.contains("biscuit"))
    }

    func testCookingNeedsTheKitchenAndFinds() async throws {
        let (game, _) = try makeStore()
        await game.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        game.addFindsForTesting([.fish: 3])
        let fish = game.shelf.count(of: .fish)
        XCTAssertFalse(game.cook(.fishBiscuit), "No kitchen yet")
        game.player?.builtRooms = [.livingRoom, .kitchen]
        XCTAssertTrue(game.cook(.fishBiscuit))
        XCTAssertEqual(game.treats.count(of: .fishBiscuit), 1)
        XCTAssertEqual(game.shelf.count(of: .fish), fish - 2)
        XCTAssertEqual(game.shelfKinds.contains(.fish), game.shelf.count(of: .fish) > 0, "The shelf shows only what you have")
    }

    func testTreatButtonUsesTheJarFirst() async throws {
        let (game, _) = try makeStore()
        await game.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        game.addFindsForTesting([.fish: 2])
        game.receiveTreat(.seaweedRoll)
        XCTAssertEqual(game.giveTreat(), .treat(.seaweedRoll))
        XCTAssertEqual(game.giveTreat(), .fish)
        XCTAssertEqual(game.giveTreat(), .fish, "Every fish can be a treat")
        while game.shelf.count(of: .fish) > 0 { _ = game.giveTreat() }
        XCTAssertNil(game.giveTreat(), "No fish left")
    }

    func testCollectionCountsOnlyCatsYouCanMeet() async throws {
        let (game, _) = try makeStore()
        await game.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        XCTAssertEqual(CatCatalogue.metCount(game.catsMet, region: "SG"), 0, "Your own cat isn't counted")
        game.meetCat("friend:jamie")
        game.meetCat("biscuit")
        XCTAssertEqual(CatCatalogue.metCount(game.catsMet, region: "SG"), 1, "Friends' cats aren't counted")
    }

    func testUncoveringALandmarkMeetsItsCat() async throws {
        let (game, _) = try makeStore()
        await game.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        game.receiveExploreHelp(areas: 60)
        for id in ["koi", "bamboo", "pebble", "jasmine"] { XCTAssertTrue(game.catsMet.contains(id), id) }
    }

    // MARK: - Seasonal events

    private func eventStore(on day: String, steps: Int) throws -> (GameStore, DemoStepSource) {
        let container = try Persistence.makeContainer(inMemory: true)
        // The pretend date isn't the real today, so the demo source answers from the last day of history.
        let source = DemoStepSource(today: DaySteps(walking: steps, running: 0), history: [steps])
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "Asia/Singapore") ?? .current
        var parts = DateComponents(); parts.year = 2027; parts.month = 2; parts.hour = 12
        parts.day = Int(day.suffix(2)) ?? 6
        let date = calendar.date(from: parts) ?? Date()
        let store = GameStore(steps: source, context: ModelContext(container), calendar: calendar, now: { date })
        store.eventsProvider = { BuiltInEvents.all }
        return (store, source)
    }

    func testAGoalDayDuringAnEventBringsAnEventFindOnce() async throws {
        let (store, _) = try eventStore(on: "2027-02-06", steps: 7_200)
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)
        XCTAssertEqual(store.activeEvents.map(\.id), ["lunarNewYear"])
        await store.refresh()
        XCTAssertEqual(store.todaysEventItems.map(\.id), ["lny.mandarin"])
        XCTAssertTrue(store.eventProgress.owned.contains("lny.mandarin"))
        // Reading steps again the same day brings nothing more.
        await store.refresh()
        store.recordEventGoalDayIfReached()
        XCTAssertEqual(store.todaysEventItems.count, 1)
        XCTAssertEqual(store.eventProgress.goalDays(in: BuiltInEvents.lunarNewYear2027), 1)
    }

    func testNoEventFindBeforeTheGoal() async throws {
        let (store, source) = try eventStore(on: "2027-02-06", steps: 0)
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)
        source.history = [3_000]
        await store.refresh()
        XCTAssertTrue(store.todaysEventItems.isEmpty)
    }

    func testNoEventOutsideItsDates() async throws {
        let (store, _) = try eventStore(on: "2027-02-25", steps: 7_200)
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        store.updateGoal(DailyGoal(target: 7_000), spreadFinds: false)
        await store.refresh()
        XCTAssertTrue(store.activeEvents.isEmpty)
        XCTAssertTrue(store.todaysEventItems.isEmpty)
    }

    func testEventStoreKeepsBuiltInEventsWhenCloudKitFails() async {
        struct Failing: EventContentService { func fetchEvents() async throws -> [GameEvent] { throw URLError(.notConnectedToInternet) } }
        let events = EventStore(service: Failing(), cacheURL: nil)
        await events.refresh()
        XCTAssertTrue(events.lastRefreshFailed)
        XCTAssertEqual(events.events.count, BuiltInEvents.all.count, "the built-in events stay")
    }

    func testEventStoreTakesANewerEventFromCloudKitAndSavesIt() async throws {
        struct Remote: EventContentService {
            func fetchEvents() async throws -> [GameEvent] {
                var fixed = BuiltInEvents.lunarNewYear2027; fixed.version = 2
                var broken = BuiltInEvents.lunarNewYear2027; broken.id = "broken"; broken.finds = []
                return [fixed, broken]
            }
        }
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("events-\(UUID().uuidString).json")
        let events = EventStore(service: Remote(), cacheURL: url)
        await events.refresh()
        XCTAssertFalse(events.lastRefreshFailed)
        XCTAssertEqual(events.events.first { $0.id == "lunarNewYear" }?.version, 2)
        // Offline next launch: the saved copy still has the newer version.
        struct Offline: EventContentService { func fetchEvents() async throws -> [GameEvent] { throw URLError(.notConnectedToInternet) } }
        XCTAssertEqual(EventStore(service: Offline(), cacheURL: url).events.first { $0.id == "lunarNewYear" }?.version, 2)
    }

    // MARK: - Walk encounters

    func testAMorningWalkCanBringToast() async throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let source = DemoStepSource(today: DaySteps(walking: 1_800, running: 0))
        source.morningSteps = 1_500
        let store = GameStore(steps: source, context: ModelContext(container))
        store.encounterRoll = { 0 }
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        source.today = DaySteps(walking: 1_900, running: 0)
        await store.refresh()
        XCTAssertEqual(store.pendingMetCat?.id, "toast")
        XCTAssertTrue(store.catsMet.contains("toast"))
    }

    func testNoCatOnAnUnluckyFirstTry() async throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let source = DemoStepSource(today: DaySteps(walking: 1_800, running: 0))
        source.morningSteps = 1_500
        let store = GameStore(steps: source, context: ModelContext(container))
        store.encounterRoll = { 0.999 }
        await store.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        source.today = DaySteps(walking: 1_900, running: 0)
        await store.refresh()
        XCTAssertNil(store.pendingMetCat)
        XCTAssertFalse(store.catsMet.contains("toast"))
    }
}
