import SwiftUI
import WidgetKit
import MeowtownCore

/// The widget's look, shared with the app so the widget preview screen shows exactly what the Home Screen shows.
struct MochiWidgetView: View {
    let snapshot: WidgetSnapshot
    let family: WidgetFamily
    /// The moment this widget shows, so the cat's pose and the light follow the clock between app opens.
    var date: Date = Date()
    private var s: WidgetSnapshot { snapshot }
    private var hour: Int { Calendar.current.component(.hour, from: date) }
    private var night: Bool { hour >= 23 || hour < 6 }
    private var evening: Bool { hour >= 19 || hour < 6 }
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
                ProgressView(value: s.progress).tint(.primary)
                updatedLine
            }
        case .accessoryInline:
            Text("\(s.catName): \(s.steps.formatted()) steps")
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 6) {
            PixelSprite(grid: sprite.grid, coat: coat, scale: 3, flipped: sprite.flipped,
                        outfits: s.outfits, outfitPose: sprite.pose)
            Spacer(minLength: 0)
            Text(s.steps.formatted()).font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
            Text(nextLine).font(.caption2).foregroundStyle(Theme.ink2).lineLimit(2)
            ProgressView(value: s.progress).tint(Theme.walk)
            updatedLine.foregroundStyle(Theme.ink2)
        }
    }

    private var medium: some View {
        HStack(spacing: 12) {
            RoomScene(room: RoomKind(rawValue: s.roomRaw) ?? .livingRoom, evening: evening, shelf: s.shelf,
                      coat: coat, pose: night ? .sleeping : .sitting, outfits: s.outfits,
                      furniture: s.furniture, wall: s.wall,
                      accessibilityText: Text("\(s.catName)'s room"), frozenAt: date.timeIntervalSinceReferenceDate)
            VStack(alignment: .leading, spacing: 4) {
                Text(s.steps.formatted()).font(.title2.weight(.bold)).foregroundStyle(Theme.ink)
                Text("of \(s.goal.formatted()) steps").font(.caption).foregroundStyle(Theme.ink2)
                ProgressView(value: s.progress).tint(Theme.walk)
                Text(nextLine).font(.caption2).foregroundStyle(Theme.ink2).lineLimit(2)
                if let visitor = s.visitorName {
                    Text("\(visitor) is visiting").font(.caption2).foregroundStyle(Theme.ink2)
                }
                updatedLine.foregroundStyle(Theme.ink2)
            }
        }
    }

    /// The small widget's cat: asleep at night, otherwise whatever the room shows at this moment.
    private var sprite: (grid: [String], pose: OutfitPose, flipped: Bool) {
        if night { return (SpriteGrids.sleep, .lie, false) }
        let state = IdleBehaviour.state(at: date.timeIntervalSinceReferenceDate)
        switch state.kind {
        case .walk, .stretch: return (SpriteGrids.walk, .walk, state.facingLeft)
        case .loaf: return (SpriteGrids.loaf, .lie, state.facingLeft)
        case .nap: return (SpriteGrids.sleep, .lie, state.facingLeft)
        case .sit, .lookAround: return (SpriteGrids.sit, .sit, state.facingLeft)
        }
    }

    /// When the step count was last read, the same as on the Lock Screen, so a quiet number never looks stuck.
    private var updatedLine: some View {
        Text("Updated \(s.updated.formatted(date: .omitted, time: .shortened))")
            .font(.caption2).lineLimit(1).minimumScaleFactor(0.8)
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

struct LockScreenWalkView: View {
    let attributes: WalkActivityAttributes
    let state: WalkActivityAttributes.ContentState

    var body: some View {
        HStack(spacing: 12) {
            PixelSprite(grid: SpriteGrids.walk, coat: Coat(rawValue: attributes.coatRaw) ?? .calico, scale: 3)
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Text("\(attributes.catName)'s walk").font(.subheadline.weight(.semibold)).foregroundStyle(.primary)
                    Spacer()
                    Text("\(state.steps.formatted()) of \(state.goal.formatted())").font(.subheadline).foregroundStyle(.secondary)
                }
                ProgressView(value: Double(state.steps), total: Double(max(1, state.goal))).tint(Theme.walk)
                if let updated = state.updatedAt {
                    Text("Updated \(updated.formatted(date: .omitted, time: .shortened))")
                        .font(.caption2).foregroundStyle(.secondary)
                }
            }
        }
        .padding(16)
    }
}

/// Words and numbers shared by the Dynamic Island and its preview.
enum WalkText {
    static func short(_ steps: Int) -> String {
        steps >= 1_000 ? String(format: "%.1fk", Double(steps) / 1_000) : "\(steps)"
    }

    static func compact(_ state: WalkActivityAttributes.ContentState) -> String {
        state.isRunning ? String(localized: "Run \(short(state.steps))") : short(state.steps)
    }

    static func islandLine(_ state: WalkActivityAttributes.ContentState, catName: String) -> String {
        if state.isRunning { return String(localized: "Zoomies! Running steps count double for finds.") }
        guard let next = state.nextFindSteps else { return String(localized: "Goal reached. \(catName) is heading home.") }
        let left = max(0, next - state.steps).formatted()
        if let name = state.nextFindName { return String(localized: "\(left) steps to \(name.lowercased())") }
        return String(localized: "\(left) steps to the surprise")
    }
}

/// The expanded Dynamic Island's bottom row.
struct IslandBottomView: View {
    let attributes: WalkActivityAttributes
    let state: WalkActivityAttributes.ContentState

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            ProgressView(value: Double(state.steps), total: Double(max(1, state.goal))).tint(Theme.walk)
            Text(WalkText.islandLine(state, catName: attributes.catName)).font(.caption)
        }
    }
}
