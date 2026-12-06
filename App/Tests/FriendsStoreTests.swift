import XCTest
import SwiftData
import MeowtownCore
@testable import Meowtown

@MainActor
final class FriendsStoreTests: XCTestCase {
    private func make() async throws -> (FriendsStore, GameStore, DemoFriendsService) {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let game = GameStore(steps: DemoStepSource(), context: context)
        await game.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        let service = DemoFriendsService()
        let store = FriendsStore(service: service, context: context, game: game)
        return (store, game, service)
    }

    func testHelpingAFriendExploreSendsAreasNotSteps() async throws {
        let (store, game, service) = try await make()
        await store.refresh()
        let player = try XCTUnwrap(game.player)
        player.exploreSteps = 60 * TownMap.stepsPerArea   // nothing left to uncover
        XCTAssertTrue(game.town.isAllExplored)
        game.setHelping("jamie")
        player.helpStepsToSend = 2 * TownMap.stepsPerArea + 400
        await store.refresh()
        let mail = try XCTUnwrap(service.sent.first { $0.0.kind == .helpExplore }?.0)
        XCTAssertEqual(mail.count, 2, "Whole areas go, never the step count")
        XCTAssertEqual(player.helpStepsToSend, 400)
    }

    func testHelpFromAFriendClearsClouds() async throws {
        let (_, game, _) = try await make()
        let before = game.town.areasCleared
        game.receiveExploreHelp(areas: 2)
        XCTAssertEqual(game.town.areasCleared, before + 2)
    }

    func testGivingATreat() async throws {
        let (store, game, service) = try await make()
        let none = await store.leave(find: nil, treat: .fishBiscuit, note: "", for: "jamie")
        XCTAssertNotNil(none, "The jar is empty")
        game.receiveTreat(.fishBiscuit)
        let ok = await store.leave(find: nil, treat: .fishBiscuit, note: "", for: "jamie")
        XCTAssertNil(ok)
        XCTAssertEqual(game.treats.total, 0)
        XCTAssertEqual(service.sent.last?.0.treat, .fishBiscuit)
        XCTAssertEqual(service.sent.last?.0.kind, .gift)
    }

    func testInboxFillsTheGuestBookAndShelf() async throws {
        let (store, game, _) = try await make()
        await store.refresh()
        XCTAssertEqual(store.friends.count, 4)
        XCTAssertEqual(store.guestBook.count, 3)
        XCTAssertEqual(store.corkboard.count, 3)
        XCTAssertEqual(game.shelf.count(of: .flower), 1, "Jamie's gift is on the shelf")
        // A second refresh doesn't add the same mail twice.
        await store.refresh()
        XCTAssertEqual(store.guestBook.count, 3)
    }

    func testBlockingRemovesTheirNotesQuietly() async throws {
        let (store, _, _) = try await make()
        await store.refresh()
        await store.block("sam")
        XCTAssertNil(store.friend("sam"))
        XCTAssertFalse(store.guestBook.contains { $0.fromFriendID == "sam" })
    }

    func testGiftsNeedTheFind() async throws {
        let (store, game, service) = try await make()
        await store.refresh()
        let error = await store.leave(find: .lantern, note: "Hi", for: "jamie")
        XCTAssertNotNil(error, "No lantern to give")
        game.addFindsForTesting([.fish: 2])
        let before = game.shelf.count(of: .fish)
        let ok = await store.leave(find: .fish, note: "For Pepper", for: "jamie")
        XCTAssertNil(ok)
        XCTAssertEqual(game.shelf.count(of: .fish), before - 1)
        XCTAssertEqual(service.sent.count, 1)
    }

    func testJustANote() async throws {
        let (store, _, service) = try await make()
        let error = await store.leave(find: nil, note: "  Hello Pepper  ", for: "jamie")
        XCTAssertNil(error)
        XCTAssertEqual(service.sent.first?.0.note, "Hello Pepper")
        let empty = await store.leave(find: nil, note: "   ", for: "jamie")
        XCTAssertNotNil(empty)
    }

    func testVisitorsAtHome() async throws {
        let (store, _, _) = try await make()
        await store.refresh()
        XCTAssertEqual(store.visitors.map(\.catName), ["Tofu"])
    }

    func testVisitNotificationsRespectTheCap() async throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let notifier = RecordingNotifier()
        let noon = Calendar.current.date(bySettingHour: 12, minute: 0, second: 0, of: Date()) ?? Date()
        let game = GameStore(steps: DemoStepSource(today: DaySteps(walking: 0, running: 0)), context: context, now: { noon }, notifier: notifier)
        await game.adopt(catName: "Mochi", sex: .girl, coat: .calico)
        game.setNotificationsPerDay(1)
        game.isInForeground = false
        let store = FriendsStore(service: DemoFriendsService(), context: context, game: game)
        await store.refresh()
        await game.noticeTask?.value
        XCTAssertEqual(notifier.sent.count, 1, "Three letters arrive, one notification")
    }

    func testStartingAndChippingInToAProject() async throws {
        let (store, game, service) = try await make()
        await store.refresh()
        let error = await store.startProject(.cafe, with: ["priya"])
        XCTAssertNil(error)
        XCTAssertEqual(store.projects.count, 1)
        XCTAssertEqual(service.sent.last?.0.kind, .projectInvite)
        game.addFindsForTesting([.fish: 5])
        let before = game.shelf.count(of: .fish)
        let id = store.projects[0].id
        let given = await store.chipIn([.fish: 10], to: id)
        XCTAssertGreaterThan(given, 0)
        XCTAssertEqual(game.shelf.count(of: .fish), before - given, "Every find can go, only what's needed is taken")
        XCTAssertEqual(service.sent.last?.0.kind, .chipIn)
    }

    func testHawkerCentreNeedsFourFriends() async throws {
        let (store, _, _) = try await make()
        await store.refresh()
        let error = await store.startProject(.hawkerCentre, with: ["jamie", "sam"])
        XCTAssertNotNil(error)
    }

    // MARK: - Delete account

    func testDeleteAccountClearsFriendsWhenICloudIsDone() async throws {
        let (store, _, _) = try await make()
        await store.refresh()
        XCTAssertFalse(store.friends.isEmpty)
        let message = await store.deleteAccount()
        XCTAssertNil(message)
        XCTAssertTrue(store.friends.isEmpty)
    }

    func testDeleteAccountKeepsEverythingWhenICloudCantBeReached() async throws {
        let container = try Persistence.makeContainer(inMemory: true)
        let context = ModelContext(container)
        let game = GameStore(steps: DemoStepSource(), context: context)
        let store = FriendsStore(service: OfflineFriendsService(), context: context, game: game)
        let message = await store.deleteAccount()
        XCTAssertNotNil(message, "the person is told and can try again")
    }
}


/// Every call fails as if iCloud can't be reached.
@MainActor
private final class OfflineFriendsService: FriendsService {
    func friends() async throws -> [Friend] { throw FriendsError.offline }
    func inbox() async throws -> [Mail] { throw FriendsError.offline }
    func clearInbox(_ ids: [String]) async throws { throw FriendsError.offline }
    func send(_ mail: Mail, to friendID: String) async throws { throw FriendsError.offline }
    func publish(cat: Friend) async throws { throw FriendsError.offline }
    func inviteLink() async throws -> URL { throw FriendsError.offline }
    func remove(_ friendID: String) async throws { throw FriendsError.offline }
    func deleteAll() async throws { throw FriendsError.offline }
}
