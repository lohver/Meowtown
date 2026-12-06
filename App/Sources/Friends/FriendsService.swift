import Foundation
import MeowtownCore

enum FriendsError: LocalizedError {
    case notSignedIn, offline, unavailable

    var errorDescription: String? {
        switch self {
        case .notSignedIn: return String(localized: "Sign in to iCloud in Settings to add friends.")
        case .offline: return String(localized: "You're offline. Friends will catch up when you're back online.")
        case .unavailable: return String(localized: "Friends aren't available right now. Please try again later.")
        }
    }
}

/// Everything that goes between you and your friends. Steps and Health data never go through here.
@MainActor
protocol FriendsService: AnyObject {
    func friends() async throws -> [Friend]
    func inbox() async throws -> [Mail]
    /// Removes mail that has been moved into the app's own storage.
    func clearInbox(_ ids: [String]) async throws
    func send(_ mail: Mail, to friendID: String) async throws
    /// What friends see of you: your cat and what it's doing. Never steps unless you turned that on.
    func publish(cat: Friend) async throws
    func inviteLink() async throws -> URL
    func remove(_ friendID: String) async throws
    /// Deletes everything of yours on the server: your home, your cat's profile, mail and your invite.
    /// Friends stop seeing you, and you leave their homes.
    func deleteAll() async throws
}

/// Pretend friends for the simulator, screenshots and tests.
@MainActor
final class DemoFriendsService: FriendsService {
    private(set) var sent: [(Mail, String)] = []
    private var pending: [Mail]
    private var list: [Friend]

    init(now: Date = Date()) {
        let hour: TimeInterval = 3_600
        var jamie = Friend(id: "jamie", name: "Jamie", catName: "Pepper", coat: .black, personality: .shy,
                   status: CatStatus(activity: .atHome, room: .livingRoom, guests: 0, seats: 4))
        jamie.wall = .blue
        jamie.townAreas = 13
        list = [
            jamie,
            Friend(id: "sam", name: "Sam", catName: "Kiwi", coat: .ginger, personality: .playful,
                   status: CatStatus(activity: .visiting, visitingFriendID: "priya")),
            Friend(id: "priya", name: "Priya", catName: "Oreo", coat: .tuxedo, personality: .curious,
                   status: CatStatus(activity: .atHome, guests: 2, seats: 5)),
            Friend(id: "weiling", name: "Wei Ling", catName: "Tofu", coat: .grey, personality: .sleepy,
                   status: CatStatus(activity: .visiting, visitingFriendID: FriendsStore.meID)),
        ]
        pending = [
            Mail(id: "demo-1", kind: .gift, fromFriendID: "jamie", find: .flower,
                 note: "Pepper says thanks for the fish!", created: now.addingTimeInterval(-1 * hour)),
            Mail(id: "demo-2", kind: .gift, fromFriendID: "sam", find: .leaf,
                 note: "Kiwi napped on your rug. Sorry!", created: now.addingTimeInterval(-26 * hour)),
            Mail(id: "demo-3", kind: .note, fromFriendID: "priya",
                 note: "Cat party at ours on Saturday?", created: now.addingTimeInterval(-74 * hour)),
        ]
    }

    func friends() async throws -> [Friend] { list }
    func inbox() async throws -> [Mail] { pending }
    func clearInbox(_ ids: [String]) async throws { pending.removeAll { ids.contains($0.id) } }
    func send(_ mail: Mail, to friendID: String) async throws { sent.append((mail, friendID)) }
    func publish(cat: Friend) async throws {}
    func inviteLink() async throws -> URL {
        URL(string: "https://meowtown.app/join#meowtown-demo") ?? URL(fileURLWithPath: "/")
    }
    func remove(_ friendID: String) async throws { list.removeAll { $0.id == friendID } }
    func deleteAll() async throws { list = []; pending = [] }
}

/// Used on a device until iCloud is set up for the app. Every call explains that friends aren't available yet.
@MainActor
final class UnavailableFriendsService: FriendsService {
    func friends() async throws -> [Friend] { [] }
    func inbox() async throws -> [Mail] { [] }
    func clearInbox(_ ids: [String]) async throws {}
    func send(_ mail: Mail, to friendID: String) async throws { throw FriendsError.unavailable }
    func publish(cat: Friend) async throws {}
    func inviteLink() async throws -> URL { throw FriendsError.unavailable }
    func remove(_ friendID: String) async throws {}
    func deleteAll() async throws {}
}

/// No friends yet: a brand-new player on the simulator.
@MainActor
final class EmptyFriendsService: FriendsService {
    func friends() async throws -> [Friend] { [] }
    func inbox() async throws -> [Mail] { [] }
    func clearInbox(_ ids: [String]) async throws {}
    func send(_ mail: Mail, to friendID: String) async throws {}
    func publish(cat: Friend) async throws {}
    func inviteLink() async throws -> URL {
        URL(string: "https://meowtown.app/join#meowtown-demo") ?? URL(fileURLWithPath: "/")
    }
    func remove(_ friendID: String) async throws {}
    func deleteAll() async throws {}
}
