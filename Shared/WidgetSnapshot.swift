import Foundation
import MeowtownCore
#if canImport(ActivityKit)
import ActivityKit
#endif

/// What the widgets and Live Activity show. Written by the app, read by the widget extension.
/// Holds today's numbers only; nothing here leaves the phone.
struct WidgetSnapshot: Codable, Equatable {
    var catName: String
    var coatRaw: String
    var roomRaw: String
    var isEvening: Bool
    var steps: Int
    var goal: Int
    var nextFindSteps: Int?
    var nextFindName: String?
    var visitorName: String?
    var updated: Date
    /// What your cat is wearing, so the widget matches the room. Optional so older saved snapshots still load.
    var outfitsRaw: [String]? = nil

    /// The room as you've decorated it, so the widget shows the same room as the app.
    var furnitureRaw: [String]? = nil
    var wallRaw: String? = nil
    var shelfRaw: [String]? = nil

    var outfits: [Outfit] { (outfitsRaw ?? []).compactMap(Outfit.init(rawValue:)) }
    var furniture: [Furniture] { (furnitureRaw ?? []).compactMap(Furniture.init(rawValue:)) }
    var wall: WallStyle { wallRaw.flatMap(WallStyle.init(rawValue:)) ?? .cream }
    var shelf: Set<FindKind> { Set((shelfRaw ?? []).compactMap(FindKind.init(rawValue:))) }

    static let placeholder = WidgetSnapshot(catName: "Mochi", coatRaw: "calico", roomRaw: "livingRoom", isEvening: false,
                                            steps: 5_180, goal: 7_000, nextFindSteps: 7_000, nextFindName: nil,
                                            visitorName: "Pepper", updated: Date())

    var progress: Double { goal > 0 ? min(1, Double(steps) / Double(goal)) : 0 }
}

/// Shared storage between the app and its widgets.
enum SnapshotStore {
    static let appGroup = "group.com.lohver.meowtown"
    private static let key = "widget.snapshot"

    static func save(_ snapshot: WidgetSnapshot) {
        guard let defaults = UserDefaults(suiteName: appGroup),
              let data = try? JSONEncoder().encode(snapshot) else { return }
        defaults.set(data, forKey: key)
    }

    static func clear() {
        UserDefaults(suiteName: appGroup)?.removeObject(forKey: key)
    }

    static func load() -> WidgetSnapshot? {
        guard let data = UserDefaults(suiteName: appGroup)?.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(WidgetSnapshot.self, from: data)
    }
}

#if canImport(ActivityKit)
/// The walk Live Activity: today's steps on the Lock Screen and in the Dynamic Island.
struct WalkActivityAttributes: ActivityAttributes {
    struct ContentState: Codable, Hashable {
        var steps: Int
        var goal: Int
        var nextFindSteps: Int?
        var nextFindName: String?
        var isRunning: Bool
        /// When the count was last read. While the phone is locked iOS only wakes the app now and then,
        /// so the Lock Screen says when the number is from instead of looking stuck.
        var updatedAt: Date? = nil
    }

    var catName: String
    var coatRaw: String
}
#endif
