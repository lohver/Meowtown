import Foundation
import Observation
import SwiftData
import CloudKit
import MeowtownCore

/// Friends, visits, gifts and the guest book. Everything is saved locally first and sent when online.
@MainActor
@Observable
final class FriendsStore {
    private(set) var friends: [Friend] = []
    private(set) var inbox: [Mail] = []
    private(set) var errorMessage: String?
    private(set) var isLoading = false
    /// Set when your cat came home from a friend's while you were away.
    var welcomeHome: (friend: Friend, souvenir: FindKind)?

    @ObservationIgnored let service: FriendsService
    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let game: GameStore

    init(service: FriendsService, context: ModelContext, game: GameStore) {
        self.service = service
        self.context = context
        self.game = game
        loadLocal()
    }

    // MARK: - What the screens show

    /// Every note friends have left, newest first.
    var guestBook: [Mail] { inbox.filter(\.pinsToCorkboard).sorted { $0.created > $1.created } }
    /// The newest few, pinned to the corkboard on the living room wall.
    var corkboard: [Mail] { FriendRules.corkboard(inbox) }
    var unreadCount: Int { unreadIDs.count }
    private var unreadIDs: Set<String> = []

    func friend(_ id: String) -> Friend? { friends.first { $0.id == id } }

    /// How friends' records refer to you. CloudKit maps your user record to this when reading friends' status.
    nonisolated static let meID = "me"

    /// Friends' cats visiting you now, up to the seats in your house.
    var visitors: [Friend] {
        Array(friends.filter { $0.status.activity == .visiting && $0.status.visitingFriendID == Self.meID }
            .prefix(game.totalGuestSeats))
    }

    // MARK: - Sync

    func refresh() async {
        isLoading = true
        defer { isLoading = false }
        do {
            let remote = try await service.friends()
            for friend in remote where !isBlocked(friend.id) {
                upsert(friend)
                game.meetCat("friend:\(friend.id)")
            }
            loadLocal()
            let arrived = try await service.inbox()
            for mail in arrived where !isBlocked(mail.fromFriendID) {
                receive(mail)
            }
            try await service.clearInbox(arrived.map(\.id))
            queueExploreHelp()
            await flushOutbox()
            checkWanderedHome()
            if let me = game.profileForFriends() { try await service.publish(cat: me) }
            errorMessage = nil
        } catch {
            errorMessage = Self.message(for: error)
            Log.app.error("Friends refresh failed: \(error.localizedDescription, privacy: .public)")
        }
        save()
        loadLocal()
    }

    static func message(for error: Error) -> String? {
        if let ck = error as? CKError {
            if [.networkUnavailable, .networkFailure, .serviceUnavailable].contains(ck.code) {
                return FriendsError.offline.errorDescription
            }
            if ck.code == .notAuthenticated { return FriendsError.notSignedIn.errorDescription }
            if ck.code == .quotaExceeded { return String(localized: "Your iCloud storage is full. Free up a little space in Settings to add friends.") }
            // Anything else: say so plainly, with iCloud's own number so it can be looked up.
            return String(localized: "iCloud didn't accept that just now (code \(ck.code.rawValue)). Please try again in a little while.")
        }
        return (error as? LocalizedError)?.errorDescription ?? FriendsError.unavailable.errorDescription
    }

    private func receive(_ mail: Mail) {
        let id = mail.id
        let existing = FetchDescriptor<MailItem>(predicate: #Predicate { $0.mailID == id })
        guard ((try? context.fetchCount(existing)) ?? 0) == 0,
              let data = try? JSONEncoder().encode(mail) else { return }
        context.insert(MailItem(mailID: mail.id, data: data, isOutgoing: false))
        if mail.kind == .gift, let find = mail.find { game.receiveGift(find) }
        if mail.kind == .gift, let treat = mail.treat { game.receiveTreat(treat) }
        if mail.kind == .projectInvite || mail.kind == .chipIn { receiveProjectMail(mail) }
        if mail.kind == .helpExplore, let areas = mail.count { game.receiveExploreHelp(areas: areas) }
        if let friend = friend(mail.fromFriendID) {
            switch mail.kind {
            case .gift: game.notifyVisit(title: String(localized: "\(friend.name) left you a gift"),
                                         body: String(localized: "\(friend.catName) dropped by. Open Meowtown to see it."))
            case .note: game.notifyVisit(title: String(localized: "A note from \(friend.name)"),
                                         body: String(localized: "It's on your corkboard."))
            case .projectInvite: game.notifyVisit(title: String(localized: "\(friend.name) started a project with you"),
                                                  body: String(localized: "Chip in some finds when you can."))
            case .chipIn: break
            case .helpExplore: game.notifyVisit(title: String(localized: "\(friend.catName) is helping you explore"),
                                                body: String(localized: "\(friend.name)'s walks are clearing your clouds."))
            default: game.notifyVisit(title: String(localized: "\(friend.catName) dropped by"), body: String(localized: "Open Meowtown to say hello."))
            }
        }
    }

    private func flushOutbox() async {
        let descriptor = FetchDescriptor<MailItem>(predicate: #Predicate { $0.isOutgoing && !$0.isSent })
        for item in (try? context.fetch(descriptor)) ?? [] {
            guard let mail = item.mail, let to = item.toFriendID else { continue }
            do {
                try await service.send(mail, to: to)
                item.isSent = true
            } catch {
                Log.app.notice("Mail waits for next time: \(error.localizedDescription, privacy: .public)")
                return
            }
        }
    }

    /// Your cat is always home when you open the app. If she went visiting while you were away, she brings a souvenir.
    private func checkWanderedHome() {
        guard let player = game.player, game.isInForeground else { return }
        let now = Date()
        defer { player.lastOpenedAt = now }
        guard let last = player.lastOpenedAt else { return }
        let hours = now.timeIntervalSince(last) / 3_600
        guard let trip = Wander.trip(hoursAway: hours, allowed: player.mochiCanWander,
                                     friendIDs: friends.filter { FriendRules.canVisit($0, hour: 14) }.map(\.id),
                                     seed: Int(last.timeIntervalSince1970 / 60)),
              let friend = friend(trip.friendID) else { return }
        game.receiveGift(trip.souvenir)
        welcomeHome = (friend, trip.souvenir)
    }

    #if DEBUG
    func pretendWanderedHome() {
        if let sam = friend("sam") { welcomeHome = (sam, .twig) }
    }
    #endif

    // MARK: - Projects with friends

    /// Projects you're part of. Every builder keeps a copy; chip-ins are sent to all of them.
    var projects: [Project] { game.player?.projects ?? [] }
    /// A building that just finished, shown once.
    var justOpened: Project?

    /// When each friend was added, for "Friends since October" on their page.
    private(set) var friendSince: [String: Date] = [:]

    /// Places you've built with this friend, finished or not, for their page.
    func builtTogether(with friendID: String) -> [Project] {
        projects.filter { $0.builders.contains(friendID) }
    }

    func names(of project: Project) -> String {
        let others = project.builders.filter { $0 != Self.meID }.map { friend($0)?.name ?? String(localized: "a friend") }
        return ListFormatter.localizedString(byJoining: others)
    }

    /// Starts a project with chosen friends. Returns a message if it can't start.
    @discardableResult
    func startProject(_ kind: BuildingKind, with friendIDs: [String]) async -> String? {
        guard let player = game.player,
              let project = kind.makeProject(id: UUID().uuidString, starter: Self.meID, friends: friendIDs) else {
            return kind.isLarge ? String(localized: "The hawker centre needs at least 4 friends.") : String(localized: "Choose at least one friend.")
        }
        player.projects = player.projects + [project]
        save()
        for id in friendIDs {
            queue(Mail(kind: .projectInvite, fromFriendID: Self.meID, project: project), to: id)
        }
        await flushOutbox()
        save()
        return nil
    }

    /// Gives finds to a project. Builders see that you chipped in, never how much.
    @discardableResult
    func chipIn(_ gifts: [FindKind: Int], to projectID: String) async -> Int {
        guard let player = game.player, var project = player.projects.first(where: { $0.id == projectID }) else { return 0 }
        var given = 0
        for (kind, wanted) in gifts {
            var sent = 0
            for _ in 0..<min(wanted, project.stillNeeded(kind)) where game.giveAway(kind) { sent += 1 }
            guard sent > 0 else { continue }
            project.record(by: Self.meID, kind: kind, count: sent)
            given += sent
            for id in project.builders where id != Self.meID {
                queue(Mail(kind: .chipIn, fromFriendID: Self.meID, find: kind, projectID: projectID, count: sent), to: id)
            }
        }
        store(project)
        await flushOutbox()
        save()
        return given
    }

    private func receiveProjectMail(_ mail: Mail) {
        guard let player = game.player else { return }
        // Services deliver projects as seen from this phone: "me" is you.
        if mail.kind == .projectInvite, let project = mail.project, !player.projects.contains(where: { $0.id == project.id }) {
            player.projects = player.projects + [project]
        } else if mail.kind == .chipIn, let id = mail.projectID, let kind = mail.find, let count = mail.count,
                  var project = player.projects.first(where: { $0.id == id }) {
            project.record(by: mail.fromFriendID, kind: kind, count: count)
            store(project)
        }
    }

    /// Walks for a friend's town, sent as whole areas so no step count leaves the phone.
    func queueExploreHelp() {
        guard let player = game.player, let friendID = player.helpingFriendID,
              friend(friendID) != nil else { return }
        let help = TownMap.helpToSend(steps: player.helpStepsToSend)
        guard help.areas > 0 else { return }
        queue(Mail(kind: .helpExplore, fromFriendID: Self.meID, count: help.areas), to: friendID)
        player.helpStepsToSend = help.leftover
    }

    private func store(_ project: Project) {
        guard let player = game.player else { return }
        player.projects = player.projects.map { $0.id == project.id ? project : $0 }
        let opened = Set(player.openedProjectsRaw.split(separator: ",").map(String.init))
        if project.isFinished && !opened.contains(project.id) {
            player.openedProjectsRaw = (opened + [project.id]).joined(separator: ",")
            justOpened = project
        }
    }

    private func queue(_ mail: Mail, to friendID: String) {
        guard let data = try? JSONEncoder().encode(mail) else { return }
        context.insert(MailItem(mailID: mail.id, data: data, isOutgoing: true, toFriendID: friendID))
    }

    // MARK: - Things you do

    /// Leaves a gift (a find) and a note, or just a note. Saved now, sent when online.
    /// Returns a message for the screen if it couldn't be left.
    @discardableResult
    func leave(find: FindKind?, treat: Treat? = nil, note: String, for friendID: String) async -> String? {
        let cleaned = FriendRules.cleanNote(note)
        guard find != nil || treat != nil || !cleaned.isEmpty else { return String(localized: "Write a note or pick a gift first.") }
        if let find, !game.giveAway(find) {
            return String(localized: "You need a \(find.localizedName.lowercased()) to give.")
        }
        if let treat, !game.giveAway(treat) {
            return String(localized: "There's no \(treat.localizedName.lowercased()) in the jar.")
        }
        let isGift = find != nil || treat != nil
        let mail = Mail(kind: isGift ? .gift : .note, fromFriendID: "me", find: find, note: cleaned, treat: treat)
        guard let data = try? JSONEncoder().encode(mail) else { return FriendsError.unavailable.errorDescription }
        context.insert(MailItem(mailID: mail.id, data: data, isOutgoing: true, toFriendID: friendID))
        save()
        await flushOutbox()
        save()
        return nil
    }

    /// Tells the friend you took a group photo with their cat. The photo itself stays on your phone.
    func sendGroupPhoto(to friendID: String) async {
        let mail = Mail(kind: .groupPhoto, fromFriendID: "me")
        guard let data = try? JSONEncoder().encode(mail) else { return }
        context.insert(MailItem(mailID: mail.id, data: data, isOutgoing: true, toFriendID: friendID))
        save()
        await flushOutbox()
        save()
    }

    func deleteNote(_ mailID: String) {
        let descriptor = FetchDescriptor<MailItem>(predicate: #Predicate { $0.mailID == mailID })
        for item in (try? context.fetch(descriptor)) ?? [] { context.delete(item) }
        save()
        loadLocal()
    }

    /// Removes a friend. Things built together stay.
    func remove(_ friendID: String) async {
        do { try await service.remove(friendID) } catch {
            Log.app.notice("Remove will retry: \(error.localizedDescription, privacy: .public)")
        }
        let descriptor = FetchDescriptor<FriendItem>(predicate: #Predicate { $0.friendID == friendID })
        for item in (try? context.fetch(descriptor)) ?? [] { context.delete(item) }
        save()
        loadLocal()
    }

    /// Blocks quietly: they leave your town, their notes go, and new invites from them are ignored. They aren't told.
    /// Deletes your data from iCloud, then from this phone. Returns a friendly message if iCloud couldn't be
    /// reached, so the person can try again; nothing on the phone is deleted until iCloud is done.
    func deleteAccount() async -> String? {
        do {
            try await service.deleteAll()
        } catch {
            Log.app.error("Account delete failed: \(error.localizedDescription, privacy: .public)")
            return String(localized: "We couldn't reach iCloud to delete your data. Check your connection and try again.")
        }
        friends = []
        return nil
    }

    func block(_ friendID: String) async {
        do { try await service.remove(friendID) } catch {
            Log.app.notice("Block will retry: \(error.localizedDescription, privacy: .public)")
        }
        let descriptor = FetchDescriptor<FriendItem>(predicate: #Predicate { $0.friendID == friendID })
        if let item = try? context.fetch(descriptor).first {
            item.isBlocked = true
        }
        for item in (try? context.fetch(FetchDescriptor<MailItem>())) ?? [] where item.mail?.fromFriendID == friendID {
            context.delete(item)
        }
        save()
        loadLocal()
    }

    func markAllRead() {
        for item in (try? context.fetch(FetchDescriptor<MailItem>(predicate: #Predicate { !$0.isOutgoing && !$0.isRead }))) ?? [] {
            item.isRead = true
        }
        save()
        loadLocal()
    }

    // MARK: - Local storage

    private func isBlocked(_ id: String) -> Bool {
        let descriptor = FetchDescriptor<FriendItem>(predicate: #Predicate { $0.friendID == id && $0.isBlocked })
        return ((try? context.fetchCount(descriptor)) ?? 0) > 0
    }

    private func upsert(_ friend: Friend) {
        let id = friend.id
        let descriptor = FetchDescriptor<FriendItem>(predicate: #Predicate { $0.friendID == id })
        if let item = try? context.fetch(descriptor).first {
            item.update(friend)
        } else if let data = try? JSONEncoder().encode(friend) {
            context.insert(FriendItem(friendID: friend.id, data: data))
        }
    }

    private func loadLocal() {
        let friendItems = (try? context.fetch(FetchDescriptor<FriendItem>(sortBy: [SortDescriptor(\.addedAt)]))) ?? []
        friends = friendItems.filter { !$0.isBlocked }.compactMap(\.friend)
        friendSince = Dictionary(friendItems.map { ($0.friendID, $0.addedAt) }, uniquingKeysWith: { first, _ in first })
        let mailItems = (try? context.fetch(FetchDescriptor<MailItem>(predicate: #Predicate { !$0.isOutgoing }))) ?? []
        inbox = mailItems.compactMap(\.mail).sorted { $0.created > $1.created }
        unreadIDs = Set(mailItems.filter { !$0.isRead }.map(\.mailID))
    }

    private func save() {
        do { try context.save() } catch {
            Log.data.error("Friends save failed: \(error.localizedDescription, privacy: .public)")
        }
    }
}
