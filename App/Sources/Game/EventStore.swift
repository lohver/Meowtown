import Foundation
import CloudKit
import Observation
import MeowtownCore

/// Where seasonal event content comes from, beyond the events built into the app.
protocol EventContentService: Sendable {
    func fetchEvents() async throws -> [GameEvent]
}

/// Events published as records in the CloudKit public database, so a new event needs no app update.
/// Each "GameEvent" record holds one event as JSON in its `json` field (docs/EVENTS.md says how to publish one).
/// Reading the public database needs no iCloud sign-in. Records that don't decode are skipped, not fatal.
struct CloudKitEventService: EventContentService {
    static let recordType = "GameEvent"

    func fetchEvents() async throws -> [GameEvent] {
        let database = CKContainer(identifier: CloudKitFriendsService.containerID).publicCloudDatabase
        let query = CKQuery(recordType: Self.recordType, predicate: NSPredicate(value: true))
        var events: [GameEvent] = []
        var cursor: CKQueryOperation.Cursor?
        var page = try await database.records(matching: query, resultsLimit: 50)
        repeat {
            for (_, result) in page.matchResults {
                guard case .success(let record) = result, let json = record["json"] as? String,
                      let event = try? JSONDecoder().decode(GameEvent.self, from: Data(json.utf8)) else {
                    Log.events.error("Skipped an event record that didn't decode")
                    continue
                }
                events.append(event)
            }
            cursor = page.queryCursor
            if let next = cursor { page = try await database.records(continuingMatchFrom: next, resultsLimit: 50) }
        } while cursor != nil
        return events
    }
}

/// No remote events: demos, tests and UI tests use only the built-in ones.
struct BuiltInOnlyEventService: EventContentService {
    func fetchEvents() async throws -> [GameEvent] { [] }
}

/// The events the app knows about: built-in ones, the last copy saved from CloudKit, and fresh ones when online.
/// Works offline from the saved copy. A failed refresh keeps what it had and tries again next time the app opens.
@MainActor
@Observable
final class EventStore {
    private(set) var events: [GameEvent]
    /// Set when the last refresh couldn't reach CloudKit. Events still show from the saved copy.
    private(set) var lastRefreshFailed = false

    @ObservationIgnored private let service: EventContentService
    @ObservationIgnored private let cacheURL: URL?

    init(service: EventContentService, cacheURL: URL? = EventStore.defaultCacheURL) {
        self.service = service
        self.cacheURL = cacheURL
        events = EventCalendar.merge(BuiltInEvents.all, Self.loadCache(from: cacheURL))
    }

    func refresh() async {
        do {
            let remote = try await service.fetchEvents()
            lastRefreshFailed = false
            events = EventCalendar.merge(BuiltInEvents.all, remote)
            saveCache(remote.filter(\.isValid))
            Log.events.info("Events refreshed: \(remote.count) from CloudKit")
        } catch {
            lastRefreshFailed = true
            Log.events.error("Event refresh failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: - Saved copy

    nonisolated static var defaultCacheURL: URL? {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first?
            .appendingPathComponent("events.json")
    }

    nonisolated private static func loadCache(from url: URL?) -> [GameEvent] {
        guard let url, let data = try? Data(contentsOf: url) else { return [] }
        do { return try JSONDecoder().decode([GameEvent].self, from: data) } catch {
            Log.events.error("Saved events didn't decode: \(error.localizedDescription, privacy: .public)")
            return []
        }
    }

    private func saveCache(_ remote: [GameEvent]) {
        guard let cacheURL else { return }
        do {
            try FileManager.default.createDirectory(at: cacheURL.deletingLastPathComponent(), withIntermediateDirectories: true)
            try JSONEncoder().encode(remote).write(to: cacheURL, options: .atomic)
        } catch {
            Log.events.error("Couldn't save events: \(error.localizedDescription, privacy: .public)")
        }
    }
}
