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
            MochiWidgetView(entry: entry)
                .containerBackground(for: .widget) { Theme.cream }
        }
        .configurationDisplayName(Text("Your cat"))
        .description(Text("Today's steps and what your cat is up to."))
        .supportedFamilies([.systemSmall, .systemMedium, .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

struct MochiWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: SnapshotEntry
    private var s: WidgetSnapshot { entry.snapshot }
    private var coat: Coat { Coat(rawValue: s.coatRaw) ?? .calico }

    var body: some View {
        switch family {
        case .systemSmall: small
        case .systemMedium: medium
        case .accessoryCircular:
            Gauge(value: s.progress) { Image(systemName: "pawprint.fill") } currentValueLabel: {
                Text(shortSteps)
            }
            .gaugeStyle(.accessoryCircular)
        case .accessoryRectangular:
            VStack(alignment: .leading, spacing: 2) {
                Text("\(s.catName)'s walk").font(.headline)
                Text("\(s.steps.formatted()) of \(s.goal.formatted())")
                ProgressView(value: s.progress)
            }
        case .accessoryInline:
            Text("\(s.catName): \(s.steps.formatted()) steps")
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            PixelSprite(grid: SpriteGrids.sit, coat: coat, scale: 3)
            Spacer(minLength: 0)
            Text(s.steps.formatted()).font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
            Text(nextLine).font(.caption2).foregroundStyle(Theme.ink2).lineLimit(2)
            ProgressView(value: s.progress).tint(Theme.walk)
        }
    }

    private var medium: some View {
        HStack(spacing: 12) {
            RoomScene(room: RoomKind(rawValue: s.roomRaw) ?? .livingRoom, evening: s.isEvening, shelf: [],
                      coat: coat, pose: .sitting, accessibilityText: Text("\(s.catName)'s room"))
            VStack(alignment: .leading, spacing: 4) {
                Text(s.steps.formatted()).font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
                Text("of \(s.goal.formatted()) steps").font(.caption).foregroundStyle(Theme.ink2)
                ProgressView(value: s.progress).tint(Theme.walk)
                Text(nextLine).font(.caption2).foregroundStyle(Theme.ink2).lineLimit(2)
                if let visitor = s.visitorName {
                    Text("\(visitor) is visiting").font(.caption2).foregroundStyle(Theme.ink2)
                }
            }
        }
    }

    private var shortSteps: String {
        s.steps >= 1_000 ? String(format: "%.1fk", Double(s.steps) / 1_000) : "\(s.steps)"
    }

    private var nextLine: String {
        guard let next = s.nextFindSteps else { return String(localized: "Goal reached") }
        let left = max(0, next - s.steps)
        if let name = s.nextFindName { return String(localized: "\(left.formatted()) to \(name.lowercased())") }
        return String(localized: "\(left.formatted()) to the surprise")
    }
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
                    VStack(alignment: .leading, spacing: 4) {
                        ProgressView(value: Double(state.steps), total: Double(max(1, state.goal))).tint(Theme.walk)
                        Text(islandLine(state, catName: context.attributes.catName)).font(.caption)
                    }
                }
            } compactLeading: {
                PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 2)
            } compactTrailing: {
                Text(state.isRunning ? "Run \(short(state.steps))" : short(state.steps))
                    .font(.caption.weight(.semibold)).foregroundStyle(Theme.walk)
            } minimal: {
                PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 2)
            }
        }
    }

    private func short(_ steps: Int) -> String {
        steps >= 1_000 ? String(format: "%.1fk", Double(steps) / 1_000) : "\(steps)"
    }

    private func islandLine(_ state: WalkActivityAttributes.ContentState, catName: String) -> String {
        if state.isRunning { return String(localized: "Zoomies! Running steps count double for finds.") }
        guard let next = state.nextFindSteps else { return String(localized: "Goal reached. \(catName) is heading home.") }
        let left = max(0, next - state.steps).formatted()
        if let name = state.nextFindName { return String(localized: "\(left) steps to \(name.lowercased())") }
        return String(localized: "\(left) steps to the surprise")
    }
}

struct LockScreenWalkView: View {
    let attributes: WalkActivityAttributes
    let state: WalkActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            PixelSprite(grid: SpriteGrids.walk, coat: Coat(rawValue: attributes.coatRaw) ?? .calico, scale: 3)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(attributes.catName)'s walk").font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    Spacer()
                    Text("\(state.steps.formatted()) of \(state.goal.formatted())").font(.subheadline).foregroundStyle(Theme.ink2)
                }
                ProgressView(value: Double(state.steps), total: Double(max(1, state.goal))).tint(Theme.walk)
            }
        }
        .padding(16)
    }
}
