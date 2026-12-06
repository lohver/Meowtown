import SwiftUI
import MeowtownCore

/// Words from an event, in the player's language, falling back to English.
extension LocalizedText {
    var local: String { resolved(for: Locale.preferredLanguages) }
}

/// A seasonal event on Home: what's on, what you've found, and the keepsake still to earn.
/// Everything here is earned by walking; nothing in an event can be bought.
struct EventCard: View {
    @Environment(GameStore.self) private var game
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var popTrigger = 0
    let event: GameEvent

    var body: some View {
        let progress = game.eventProgress
        let items = event.finds + (event.keepsake.map { [$0] } ?? [])
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(event.name.local).font(.headline).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: 8)
                if let left = event.daysLeft(on: game.eventDay) {
                    Text(left == 1 ? String(localized: "Last day") : String(localized: "\(left) days left"))
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                }
            }
            Text(event.blurb.local).font(.footnote).foregroundStyle(Theme.ink2)
                .fixedSize(horizontal: false, vertical: true)
            // Found items in colour; the rest as warm silhouettes, so you can see what's still to come.
            HStack(spacing: 8) {
                ForEach(items) { item in
                    EventItemIcon(item: item, owned: progress.owns(item))
                        .frame(width: 32, height: 32)
                        .padding(4)
                        .background(item.id == event.keepsake?.id ? Theme.peach : Theme.cream,
                                    in: RoundedRectangle(cornerRadius: 8))
                        // Today's newest find gives a little hop when the card appears.
                        .phaseAnimator([0, 1, 0], trigger: popTrigger) { view, phase in
                            view.scaleEffect(item.id == game.todaysEventItems.last?.id ? 1 + 0.25 * phase : 1)
                                .offset(y: item.id == game.todaysEventItems.last?.id ? -6 * phase : 0)
                        } animation: { _ in .spring(response: 0.28, dampingFraction: 0.55) }
                }
            }
            .accessibilityHidden(true)
            .onAppear { if !reduceMotion { popTrigger += 1 } }
            Text(statusLine(progress)).font(.footnote).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
            if let visitor = event.visitor, let coat = Coat(rawValue: visitor.coat) {
                HStack(spacing: 8) {
                    PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 3).accessibilityHidden(true)
                    Text("\(visitor.name.local): \(visitor.note.local)").font(.footnote).foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
        .card()
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text(foundSummary(progress, items: items)))
        .accessibilityIdentifier("eventCard")
    }

    private func statusLine(_ progress: EventProgress) -> String {
        let found = game.todaysEventItems.filter { item in items(contains: item) }
        var lines: [String] = []
        if let newest = found.last {
            lines.append(String(localized: "\(game.catName) brought home something festive: \(newest.name.local)."))
        } else if progress.missing(in: event).isEmpty {
            lines.append(String(localized: "You've found everything for this festival."))
        } else {
            lines.append(String(localized: "Reach your goal to find the next one."))
        }
        if let keepsake = event.keepsake {
            if progress.owns(keepsake) {
                lines.append(String(localized: "The \(keepsake.name.local.lowercased()) is yours to keep."))
            } else {
                let more = max(1, event.keepsakeAfter - progress.goalDays(in: event))
                lines.append(more == 1
                    ? String(localized: "1 more goal day to earn the \(keepsake.name.local.lowercased()).")
                    : String(localized: "\(more) more goal days to earn the \(keepsake.name.local.lowercased())."))
            }
        }
        return lines.joined(separator: " ")
    }

    private func items(contains item: EventItem) -> Bool {
        event.finds.contains { $0.id == item.id } || event.keepsake?.id == item.id
    }

    private func foundSummary(_ progress: EventProgress, items: [EventItem]) -> String {
        let owned = items.filter { progress.owns($0) }.map { $0.name.local }
        return owned.isEmpty ? String(localized: "Nothing found yet.")
            : String(localized: "Found so far: \(owned.formatted(.list(type: .and))).")
    }
}

/// An event find's 16 x 16 pixel art, or its silhouette if you haven't found it yet.
struct EventItemIcon: View {
    let item: EventItem
    var owned = true

    var body: some View {
        Canvas { context, size in
            let s = size.width / CGFloat(EventItem.artSize)
            for r in item.art {
                context.fill(Path(CGRect(x: CGFloat(r.x) * s, y: CGFloat(r.y) * s, width: CGFloat(r.w) * s, height: CGFloat(r.h) * s)),
                             with: .color(owned ? Color(hex: r.rgb) : Color(hex: 0xD9C6B2)))
            }
        }
        .accessibilityLabel(Text(owned ? item.name.local : String(localized: "Not found yet")))
    }
}

/// The moment an event keepsake comes home: the keepsake big and bobbing, a few twinkles, what's left to find.
struct KeepsakeCelebration: View {
    let keepsake: EventKeepsake
    let catName: String
    let progress: EventProgress
    let today: DayKey
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var bob = false

    var body: some View {
        let missing = progress.missing(in: keepsake.event).count
        ScrollView {
            VStack(spacing: 18) {
                ZStack {
                    if !reduceMotion {
                        TimelineView(.periodic(from: .now, by: 0.3)) { context in
                            let t = Int(context.date.timeIntervalSinceReferenceDate / 0.3)
                            twinkles(t)
                        }
                    }
                    EventItemIcon(item: keepsake.item)
                        .frame(width: 160, height: 160)
                        .offset(y: bob ? -8 : 0)
                        .animation(reduceMotion ? nil : .easeInOut(duration: 1.4).repeatForever(autoreverses: true), value: bob)
                        .accessibilityLabel(Text(keepsake.item.name.local))
                }
                .frame(height: 220)
                .onAppear { bob = true }
                VStack(alignment: .leading, spacing: 12) {
                    Text(keepsake.event.name.local).font(.subheadline).foregroundStyle(Theme.ink2)
                    Text("The \(keepsake.item.name.local.lowercased()) is yours")
                        .font(.pixel(30, relativeTo: .title)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text("\(keepsake.goalDays) goal days during the festival. \(catName) brought it home to keep forever.")
                        .font(.body).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Festival finds").font(.footnote).foregroundStyle(Theme.ink2)
                        HStack(spacing: 8) {
                            ForEach(keepsake.event.finds) { item in
                                EventItemIcon(item: item, owned: progress.owns(item))
                                    .frame(width: 32, height: 32).padding(4)
                                    .background(Theme.cream, in: RoundedRectangle(cornerRadius: 8))
                            }
                        }
                        .accessibilityHidden(true)
                        Text(statusLine(missing: missing)).font(.subheadline).foregroundStyle(Theme.ink)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .card()
                    .accessibilityElement(children: .combine)
                }
                Button("Done", action: done).buttonStyle(PrimaryButtonStyle())
            }
            .padding(20)
        }
    }

    private func statusLine(missing: Int) -> String {
        guard missing > 0 else { return String(localized: "You've found everything for this festival.") }
        let days = keepsake.event.daysLeft(on: today) ?? 0
        if missing == 1 {
            return days > 1 ? String(localized: "One more to find in the next \(days) days.") : String(localized: "One more to find today.")
        }
        return String(localized: "\(missing) more to find while the festival is on.")
    }

    /// Four little sparkles that blink in turn around the keepsake.
    private func twinkles(_ t: Int) -> some View {
        let spots = [CGPoint(x: -90, y: -70), CGPoint(x: 95, y: -50), CGPoint(x: -80, y: 60), CGPoint(x: 90, y: 75)]
        return ZStack {
            ForEach(0..<spots.count, id: \.self) { i in
                Rectangle().fill(Color.white)
                    .frame(width: 10, height: 10)
                    .overlay(Rectangle().stroke(Color(hex: 0xF2C14E), lineWidth: 2))
                    .rotationEffect(.degrees(45))
                    .opacity((t + i) % 4 == 0 ? 1 : 0.15)
                    .offset(x: spots[i].x, y: spots[i].y)
            }
        }
        .accessibilityHidden(true)
    }
}

/// The moment a cat joins your walk (board C5): the cat, how it was met, and the keepsake it left.
struct MetCatCelebration: View {
    let entry: CatEntry
    let done: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var hop = false

    var body: some View {
        ScrollView {
            VStack(spacing: 18) {
                CatPortrait(look: entry.look, scale: 9)
                    .offset(y: hop ? -10 : 0)
                    .animation(reduceMotion ? nil : .spring(response: 0.35, dampingFraction: 0.45).repeatCount(2, autoreverses: true), value: hop)
                    .frame(height: 200)
                    .onAppear { hop = true }
                    .accessibilityLabel(Text(entry.name))
                VStack(alignment: .leading, spacing: 12) {
                    Text(kicker).font(.subheadline).foregroundStyle(Theme.ink2)
                    Text(title).font(.pixel(30, relativeTo: .title)).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                        .accessibilityAddTraits(.isHeader)
                    Text(line).font(.body).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    if let keepsake = entry.keepsake {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("Left you").font(.footnote).foregroundStyle(Theme.ink2)
                            Text(keepsake.name).font(.headline).foregroundStyle(Theme.ink)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .card()
                        .accessibilityElement(children: .combine)
                    }
                }
                Button("Done", action: done).buttonStyle(PrimaryButtonStyle())
            }
            .padding(20)
        }
    }

    private var kicker: String {
        switch entry.encounter {
        case .morningWalk: return String(localized: "Your morning walk")
        case .bigDay: return String(localized: "A big walking day")
        case .weekendGoal: return String(localized: "Your weekend walk")
        case .regional: return String(localized: "Someone came looking for you")
        default: return String(localized: "On your walk")
        }
    }

    private var title: String {
        if case .regional = entry.encounter { return String(localized: "\(entry.name) came to say hello") }
        return String(localized: "\(entry.name) joined your walk")
    }

    private var line: String {
        switch entry.encounter {
        case .morningWalk: return String(localized: "Only comes out for early walkers. Now in your collection.")
        case .bigDay: return String(localized: "Only stretches out for a really big walk. Now in your collection.")
        case .weekendGoal: return String(localized: "Loves a slow weekend. Now in your collection.")
        case .regional: return String(localized: "Lives in your part of the world. Now in your collection.")
        default: return String(localized: "Lives nearby and liked the look of your walk. Now in your collection.")
        }
    }
}
