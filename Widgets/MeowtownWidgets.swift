import WidgetKit
import SwiftUI
import ActivityKit
import MeowtownCore

@main
struct MeowtownWidgetBundle: WidgetBundle {
    var body: some Widget {
        MochiWidget()
        WalkLiveActivity()
    }
}

// MARK: - Home Screen and Lock Screen widget

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let snapshot: WidgetSnapshot
}

struct SnapshotProvider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry { SnapshotEntry(date: Date(), snapshot: .placeholder) }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        completion(SnapshotEntry(date: Date(), snapshot: SnapshotStore.load() ?? .placeholder))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        // The app reloads timelines whenever steps change; this is a gentle fallback.
        let entry = SnapshotEntry(date: Date(), snapshot: SnapshotStore.load() ?? .placeholder)
        let next = Calendar.current.date(byAdding: .minute, value: 30, to: Date()) ?? Date().addingTimeInterval(1_800)
        completion(Timeline(entries: [entry], policy: .after(next)))
    }
}

struct MochiWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "MochiWidget", provider: SnapshotProvider()) { entry in
            MochiWidgetEntryView(entry: entry)
                .containerBackground(for: .widget) { Theme.cream }
        }
        .configurationDisplayName(Text("Your cat"))
        .description(Text("Today's steps and what your cat is up to."))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct MochiWidgetEntryView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapshotEntry

    var body: some View { MochiWidgetView(snapshot: entry.snapshot, family: family) }
}

// MARK: - Live Activity

struct WalkLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkActivityAttributes.self) { context in
            LockScreenWalkView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(Theme.cream)
                .activitySystemActionForegroundColor(Theme.ink)
        } dynamicIsland: { context in
            let coat = Coat(rawValue: context.attributes.coatRaw) ?? .calico
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(state.steps.formatted()).font(.title3.weight(.bold))
                }
                DynamicIslandExpandedRegion(.bottom) {
                    IslandBottomView(attributes: context.attributes, state: state)
                }
            } compactLeading: {
                PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 2)
            } compactTrailing: {
                Text(WalkText.compact(state)).font(.caption.weight(.semibold)).foregroundStyle(Theme.walk)
            } minimal: {
                PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 2)
            }
        }
    }
}
