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

    func testGiftsNeedASpare() async throws {
        let (store, game, service) = try await make()
        await store.refresh()
        let error = await store.leave(find: .flower, note: "Hi", for: "jamie")
        XCTAssertNotNil(error, "Only one flower, so it stays on the shelf")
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
}

