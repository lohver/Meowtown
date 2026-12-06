import WidgetKit
import SwiftUI
import ActivityKit
import AlarmKit
import MeowtownCore

@main
struct MeowtownWidgetBundle: WidgetBundle {
    var body: some Widget {
        MochiWidget()
        WalkLiveActivity()
        if #available(iOS 26.0, *) {
            WakeAlarmLiveActivity()
        }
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
        // The cat keeps living between app opens: a moment every 15 minutes for the next three hours, each showing
        // what the cat is doing then (the same IdleBehaviour as the room) and evening or night as the clock turns.
        // The app still reloads the timeline whenever steps or outfits change.
        let snapshot = SnapshotStore.load() ?? .placeholder
        let now = Date()
        let entries = (0..<12).map { SnapshotEntry(date: now.addingTimeInterval(Double($0) * 900), snapshot: snapshot) }
        completion(Timeline(entries: entries, policy: .atEnd))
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

    var body: some View { MochiWidgetView(snapshot: entry.snapshot, family: family, date: entry.date) }
}

// MARK: - Live Activity

struct WalkLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: WalkActivityAttributes.self) { context in
            // The system's own glass background on the Lock Screen, with text that adapts to it (Alvin: no orange).
            LockScreenWalkView(attributes: context.attributes, state: context.state)
                .activityBackgroundTint(nil)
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

// MARK: - Wake-up alarm snooze

/// Shown while the wake-up alarm is snoozing. AlarmKit needs this for alarms that can snooze.
@available(iOS 26.0, *)
struct WakeAlarmLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: AlarmAttributes<WakeUpMetadata>.self) { context in
            let coat = Coat(rawValue: context.attributes.metadata?.coatRaw ?? "") ?? .calico
            let name = context.attributes.metadata?.catName ?? String(localized: "Your cat")
            HStack(spacing: 12) {
                PixelSprite(grid: SpriteGrids.sleep, coat: coat, scale: 3)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Snoozing").font(.headline).foregroundStyle(.primary)
                    Text("\(name) will try again in \(WakeAlarm.snoozeMinutes) minutes.")
                        .font(.subheadline).foregroundStyle(.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(16)
            .activityBackgroundTint(nil)
        } dynamicIsland: { context in
            let coat = Coat(rawValue: context.attributes.metadata?.coatRaw ?? "") ?? .calico
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text("Snoozing for \(WakeAlarm.snoozeMinutes) minutes").font(.subheadline)
                }
            } compactLeading: {
                PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 2)
            } compactTrailing: {
                Image(systemName: "moon.zzz.fill").foregroundStyle(Theme.walk)
            } minimal: {
                Image(systemName: "alarm.fill").foregroundStyle(Theme.walk)
            }
        }
    }
}
