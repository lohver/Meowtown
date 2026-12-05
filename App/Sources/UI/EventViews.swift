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
                }
            }
            .accessibilityHidden(true)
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
