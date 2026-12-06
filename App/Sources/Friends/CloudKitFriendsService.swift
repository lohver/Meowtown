import Foundation
import CloudKit
import MeowtownCore

/// Friends over iCloud. Each player owns a "Home" zone in their private database and shares the whole zone with friends.
/// Friends' zones appear in the shared database. Only your cat's profile and mail live here: never steps or Health data.
@MainActor
final class CloudKitFriendsService: FriendsService {
    nonisolated static let containerID = "iCloud.com.lohver.meowtown"
    private static let zoneName = "Home"
    private static let profileName = "me"

    private let container: CKContainer
    private var privateDB: CKDatabase { container.privateCloudDatabase }
    private var sharedDB: CKDatabase { container.sharedCloudDatabase }
    private var zoneReady = false
    private var myID: String?

    private var myZone: CKRecordZone.ID { CKRecordZone.ID(zoneName: Self.zoneName, ownerName: CKCurrentUserDefaultName) }

    init(container: CKContainer = CKContainer(identifier: CloudKitFriendsService.containerID)) {
        self.container = container
    }

    // MARK: - FriendsService

    func friends() async throws -> [Friend] {
        try await ready()
        let zones = try await sharedDB.allRecordZones().filter { $0.zoneID.zoneName == Self.zoneName }
        var list: [Friend] = []
        for zone in zones {
            let id = CKRecord.ID(recordName: Self.profileName, zoneID: zone.zoneID)
            guard let record = try? await sharedDB.record(for: id),
                  let data = record["data"] as? Data,
                  var friend = try? JSONDecoder().decode(Friend.self, from: data) else { continue }
            friend.id = zone.zoneID.ownerName
            list.append(friend)
        }
        return list
    }

    func inbox() async throws -> [Mail] {
        try await ready()
        let changes = try await privateDB.recordZoneChanges(inZoneWith: myZone, since: nil)
        let me = try await myUserID()
        return changes.modificationResultsByID.values.compactMap { result in
            guard case .success(let modification) = result,
                  modification.record.recordType == "Mail",
                  let data = modification.record["data"] as? Data,
                  var mail = try? JSONDecoder().decode(Mail.self, from: data) else { return nil }
            // Projects travel with real ids; on this phone, you are "me".
            mail.project?.rename(me, to: FriendsStore.meID)
            return mail
        }
    }

    func clearInbox(_ ids: [String]) async throws {
        guard !ids.isEmpty else { return }
        try await ready()
        let recordIDs = ids.map { CKRecord.ID(recordName: $0, zoneID: myZone) }
        _ = try await privateDB.modifyRecords(saving: [], deleting: recordIDs)
    }

    func send(_ mail: Mail, to friendID: String) async throws {
        try await ready()
        var outgoing = mail
        let me = try await myUserID()
        outgoing.fromFriendID = me
        outgoing.project?.rename(FriendsStore.meID, to: me)
        let zone = CKRecordZone.ID(zoneName: Self.zoneName, ownerName: friendID)
        let record = CKRecord(recordType: "Mail", recordID: CKRecord.ID(recordName: mail.id, zoneID: zone))
        record["data"] = try JSONEncoder().encode(outgoing) as CKRecordValue
        _ = try await sharedDB.modifyRecords(saving: [record], deleting: [], savePolicy: .allKeys)
    }

    func publish(cat: Friend) async throws {
        try await ready()
        let id = CKRecord.ID(recordName: Self.profileName, zoneID: myZone)
        let record = (try? await privateDB.record(for: id)) ?? CKRecord(recordType: "Profile", recordID: id)
        record["data"] = try JSONEncoder().encode(cat) as CKRecordValue
        _ = try await privateDB.modifyRecords(saving: [record], deleting: [], savePolicy: .changedKeys)
    }

    func inviteLink() async throws -> URL {
        try await ready()
        let shareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: myZone)
        if let existing = try? await privateDB.record(for: shareID) as? CKShare, let url = existing.url {
            return InviteLink.branded(from: url) ?? url
        }
        let share = CKShare(recordZoneID: myZone)
        share[CKShare.SystemFieldKey.title] = String(localized: "Visit my cat in Meowtown") as CKRecordValue
        // Anyone with your link can join, so you share it with people you know. You can remove anyone, any time.
        share.publicPermission = .readWrite
        let result = try await privateDB.modifyRecords(saving: [share], deleting: [])
        switch result.saveResults[shareID] {
        case .success(let saved)?:
            guard let url = (saved as? CKShare)?.url else { throw FriendsError.unavailable }
            return InviteLink.branded(from: url) ?? url
        case .failure(let error)?:
            Log.app.error("Invite not made: \(error.localizedDescription, privacy: .public)")
            throw error
        case nil:
            throw FriendsError.unavailable
        }
    }

    func remove(_ friendID: String) async throws {
        try await ready()
        // Leave their zone.
        let theirShare = CKRecord.ID(recordName: CKRecordNameZoneWideShare,
                                     zoneID: CKRecordZone.ID(zoneName: Self.zoneName, ownerName: friendID))
        _ = try? await sharedDB.modifyRecords(saving: [], deleting: [theirShare])
        // Take them out of yours.
        let myShareID = CKRecord.ID(recordName: CKRecordNameZoneWideShare, zoneID: myZone)
        if let share = try? await privateDB.record(for: myShareID) as? CKShare {
            for participant in share.participants where participant.userIdentity.userRecordID?.recordName == friendID {
                share.removeParticipant(participant)
            }
            _ = try await privateDB.modifyRecords(saving: [share], deleting: [])
        }
    }

    func deleteAll() async throws {
        switch try await container.accountStatus() {
        case .available: break
        case .noAccount, .restricted: return   // nothing of ours can be on iCloud without an account
        default: throw FriendsError.unavailable
        }
        // Deleting your home zone deletes everything in it, the invite share included, so friends lose access.
        do {
            _ = try await privateDB.modifyRecordZones(saving: [], deleting: [myZone])
        } catch let error as CKError where error.code == .zoneNotFound {
            // Never set up: nothing to delete.
        }
        // Leave every friend's home.
        let theirs = try await sharedDB.allRecordZones().map(\.zoneID)
        if !theirs.isEmpty { _ = try await sharedDB.modifyRecordZones(saving: [], deleting: theirs) }
        zoneReady = false
        UserDefaults.standard.removeObject(forKey: "friendSubscriptionsSaved")
    }

    // MARK: - Accepting an invite

    static func accept(_ metadata: CKShare.Metadata) async throws {
        _ = try await CKContainer(identifier: containerID).accept(metadata)
    }

    // MARK: - Setup

    private func ready() async throws {
        switch try await container.accountStatus() {
        case .available: break
        case .noAccount, .restricted: throw FriendsError.notSignedIn
        default: throw FriendsError.unavailable
        }
        guard !zoneReady else { return }
        _ = try await privateDB.modifyRecordZones(saving: [CKRecordZone(zoneID: myZone)], deleting: [])
        zoneReady = true
        await subscribeIfNeeded()
    }

    /// Silent pushes when mail lands in your home or a friend's home changes. Saved once; if it fails, friends
    /// still catch up each time the app opens, and it's tried again next launch.
    private func subscribeIfNeeded() async {
        let key = "friendSubscriptionsSaved"
        guard !UserDefaults.standard.bool(forKey: key) else { return }
        let info = CKSubscription.NotificationInfo()
        info.shouldSendContentAvailable = true
        let mail = CKRecordZoneSubscription(zoneID: myZone, subscriptionID: "home-mail")
        mail.notificationInfo = info
        let friends = CKDatabaseSubscription(subscriptionID: "friends-homes")
        friends.notificationInfo = info
        do {
            _ = try await privateDB.modifySubscriptions(saving: [mail], deleting: [])
            _ = try await sharedDB.modifySubscriptions(saving: [friends], deleting: [])
            UserDefaults.standard.set(true, forKey: key)
        } catch {
            Log.app.error("Friend subscriptions not saved: \(error.localizedDescription, privacy: .public)")
        }
    }

    private func myUserID() async throws -> String {
        if let myID { return myID }
        let id = try await container.userRecordID().recordName
        myID = id
        return id
    }
}
