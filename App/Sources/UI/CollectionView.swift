import SwiftUI
import MeowtownCore

/// Cats you've met and souvenirs Mochi has found.
struct CollectionView: View {
    @Environment(GameStore.self) private var game
    @Environment(EventStore.self) private var eventStore
    @Environment(FriendsStore.self) private var friends
    @State private var tab = 0
    @Environment(\.fold) private var fold
    /// On the open Duo, what's shown beside the grid.
    @State private var selectedCat: String?
    @State private var selectedFind: FindKind?

    var body: some View {
        if fold.isOpen {
            // Open Duo: the grid on one side, the selected cat or souvenir on the other.
            FoldColumns {
                ScrollView { grid.padding(.leading, 16).padding(.vertical, 16) }
            } trailing: {
                // The bell and your picture sit top right on every screen of the open Duo.
                VStack(alignment: .trailing, spacing: 0) {
                    HeaderButtons().padding(.top, 16).padding(.trailing, 16)
                    detail.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
                }
            }
            .background(Theme.cream)
        } else {
            ScrollView { grid.padding(16) }
                .background(Theme.cream)
        }
    }

    private var grid: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScreenHeader(subtitle: String(localized: "Everything \(game.catName) found"), title: String(localized: "Collection"),
                         showsButtons: !fold.isOpen) { EmptyView() }
            Picker(String(localized: "Show"), selection: $tab) {
                Text("Cats").tag(0)
                Text("Finds").tag(1)
            }
            .pickerStyle(.segmented)
            if tab == 0 { Text(metLine).font(.subheadline).foregroundStyle(Theme.ink2) }
            if tab == 0 { cats } else { souvenirs }
        }
    }

    /// The one place the total shows, as a plain sentence.
    private var metLine: String {
        let met = CatCatalogue.metCount(game.catsMet, region: game.region)
        let left = game.collectibleCats.count - met
        if met == 0 { return String(localized: "\(left) cats are out there to meet.") }
        if left == 0 { return String(localized: "You've met every cat in town.") }
        return met == 1 ? String(localized: "You've met 1 cat. \(left) more are out there.")
                        : String(localized: "You've met \(met) cats. \(left) more are out there.")
    }

    @ViewBuilder private var detail: some View {
        if tab == 1, let kind = selectedFind ?? FindKind.allCases.first(where: { game.shelf.count(of: $0) > 0 }) {
            SouvenirDetailView(kind: kind).id(kind)
        } else if tab == 0, let entry = game.collectibleCats.first(where: { $0.id == (selectedCat ?? firstMetCat) }) {
            CatDetailView(entry: entry, met: game.catsMet.contains(entry.id), reached: isReached(entry)).id(entry.id)
        } else {
            Text("Pick one to see its story.").font(.subheadline).foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private func isReached(_ entry: CatEntry) -> Bool {
        guard case .resident(let place) = entry.encounter else { return true }
        return place.rawValue <= game.town.areasCleared / TownMap.areasPerNeighbourhood
    }

    private var firstMetCat: String? {
        game.collectibleCats.first { game.catsMet.contains($0.id) }?.id
    }

    /// The open Duo shows a compact grid beside the cat's page, as on the board (Duo3).
    private var columns: Int { fold.isOpen ? 6 : 3 }

    /// A tile opens its detail: pushed on the phone, shown beside the grid on the open Duo.
    @ViewBuilder private func tile<Label: View, Detail: View>(isSelected: Bool, select: @escaping () -> Void,
                                                              @ViewBuilder detail: @escaping () -> Detail,
                                                              @ViewBuilder label: () -> Label) -> some View {
        if fold.isOpen {
            Button(action: select) {
                label().overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(isSelected ? Theme.ink : .clear, lineWidth: 2))
            }
            .accessibilityAddTraits(isSelected ? .isSelected : [])
        } else {
            NavigationLink(destination: detail, label: label)
        }
    }

    /// One layout everywhere (board C1 and C1c): rare cats, your regional cat, neighbourhood cats by neighbourhood,
    /// then friends' cats, which aren't counted.
    private var cats: some View {
        let met = game.catsMet
        let region = game.region
        let rare = CatCatalogue.rare
        let regional = CatCatalogue.collectible(region: region).filter { if case .regional = $0.encounter { return true }; return false }
        let reached = game.town.areasCleared / TownMap.areasPerNeighbourhood
        return VStack(alignment: .leading, spacing: 12) {
            section(String(localized: "Rare cats"), String(localized: "Each one leaves a keepsake."), rare)
            section(String(localized: "Your regional cat"), String(localized: "One for everyone, from where you live."), regional)
            let residents = CatCatalogue.residents
            sectionHeading(String(localized: "Neighbourhood cats"), String(localized: "Met now and then on your walks."))
            ForEach(CatNeighbourhood.allCases, id: \.self) { place in
                let here = residents.filter { $0.encounter == .resident(place) }
                let title = String(localized: String.LocalizationValue(place.name))
                if place.rawValue <= reached {
                    Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                    catGrid(here)
                } else {
                    // Not reached yet: one quiet row instead of a grid of unknowns.
                    HStack(spacing: 12) {
                        HStack(spacing: 2) { ForEach(here.prefix(3)) { CatPortrait(look: $0.look, scale: 1.8).opacity(0.18).saturation(0) } }
                        VStack(alignment: .leading, spacing: 2) {
                            Text(title).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                            Text("Explore further to meet them.").font(.footnote).foregroundStyle(Theme.ink2)
                        }
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityElement(children: .combine)
                }
            }
            if !friends.friends.isEmpty {
                sectionHeading(String(localized: "Friends' cats"), String(localized: "Not part of your collection."))
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
                    ForEach(friends.friends) { friend in
                        VStack(spacing: 6) {
                            PixelSprite(grid: SpriteGrids.head, coat: friend.coat, scale: 5)
                            Text(friend.catName).font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                            Text("\(friend.name)'s cat").font(.caption2).foregroundStyle(Theme.ink2)
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 112)
                        .padding(6)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    private func sectionHeading(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.headline).foregroundStyle(Theme.ink)
            Text(subtitle).font(.footnote).foregroundStyle(Theme.ink2)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    @ViewBuilder private func section(_ title: String, _ subtitle: String, _ entries: [CatEntry]) -> some View {
        sectionHeading(title, subtitle)
        catGrid(entries)
    }

    private func catGrid(_ entries: [CatEntry]) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
            ForEach(entries) { entry in
                let met = game.catsMet.contains(entry.id)
                tile(isSelected: (selectedCat ?? firstMetCat) == entry.id, select: { selectedCat = entry.id },
                     detail: { CatDetailView(entry: entry, met: met, reached: isReached(entry)) }) {
                VStack(spacing: 6) {
                    // As on the board (C1): each cat on a peach square. Unmet cats are a flat, warm
                    // silhouette of the same shape, so the hint has something to point at.
                    Group {
                        if met {
                            CatPortrait(look: entry.look, scale: fold.isOpen ? 2 : 3)
                        } else {
                            Color(hex: 0xD9C6B2).mask(CatPortrait(look: entry.look, scale: fold.isOpen ? 2 : 3))
                        }
                    }
                    .frame(height: fold.isOpen ? 36 : 54, alignment: .bottom)
                    // On the open Duo the grid is six to a row in half the screen, so the square takes the column's width.
                    .frame(width: fold.isOpen ? nil : 68, height: fold.isOpen ? 44 : 68)
                    .frame(maxWidth: fold.isOpen ? .infinity : nil)
                    .background(Theme.peach, in: RoundedRectangle(cornerRadius: 12))
                    Text(met ? entry.name : "???").font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                    if !fold.isOpen {
                        // The hint wraps well inside the tile. A line that only just fits ("community garden" in a
                        // 98 point tile) is laid out on two lines but judged clipped by VoiceOver's measure, so give
                        // the text clear room on each side and let a near-full line wrap.
                        Text(met ? entry.localizedNote : entry.localizedHint).font(.caption2).foregroundStyle(Theme.ink2)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 6)
                            .frame(maxWidth: .infinity)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if met, !fold.isOpen, let keepsake = entry.tileKeepsake {
                        Text(keepsake).font(.caption2.weight(.semibold)).foregroundStyle(Color(hex: 0xA3541F))
                            .multilineTextAlignment(.center)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .frame(maxWidth: .infinity, minHeight: fold.isOpen ? 64 : 112)
                .padding(6)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(met ? Text("\(entry.name), \(entry.localizedNote)") : Text("Not met yet, \(entry.localizedHint)"))
                }
                .buttonStyle(.plain)
                .accessibilityHint(met ? Text("Shows the story") : Text("Shows how to meet this cat"))
            }
        }
    }

    private var souvenirs: some View {
        let shelf = game.shelf
        return VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
                ForEach(FindKind.allCases.filter { shelf.count(of: $0) > 0 }, id: \.self) { kind in
                    tile(isSelected: (selectedFind ?? FindKind.allCases.first { shelf.count(of: $0) > 0 }) == kind,
                         select: { selectedFind = kind }, detail: { SouvenirDetailView(kind: kind) }) {
                    VStack(spacing: 6) {
                        FindIcon(kind: kind).frame(width: 40, height: 40)
                        Text(kind.displayName).font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                        Text(shelf.count(of: kind).formatted()).font(.caption2).foregroundStyle(Theme.ink2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 100)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityElement(children: .combine)
                    }
                    .buttonStyle(.plain)
                }
            }
            if shelf.counts.isEmpty {
                Text("\(game.catName)'s shelf is empty for now. Every walk brings something back.")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
            keepsakesSection
            festivalFinds
        }
    }

    /// Keepsakes the cats you've met left for you, and where to use each one (Alvin: he couldn't find them, and
    /// didn't know what they were for). Outfits go on in Dress up; the rest go in the living room from Decorate.
    @ViewBuilder private var keepsakesSection: some View {
        let mine = CatCatalogue.all.filter { game.keepsakes.contains($0.keepsake?.id ?? "") }
        if !mine.isEmpty {
            Text("Keepsakes").font(.headline).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 8)
            VStack(spacing: 10) {
                ForEach(mine) { cat in
                    if let keepsake = cat.keepsake { KeepsakeRow(keepsake: keepsake, from: cat.name) }
                }
            }
        }
    }

    /// Festive finds from events that have started, grouped by festival. A festival that returns (Lunar New Year)
    /// is one group: its items carry over. Not found yet: a silhouette named "???", like cats you haven't met.
    @ViewBuilder private var festivalFinds: some View {
        let progress = game.eventProgress
        let groups = festivalGroups(progress)
        if !groups.isEmpty {
            Text("Festival finds").font(.headline).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
                .padding(.top, 8)
            ForEach(groups, id: \.name) { group in
                Text(group.name).font(.footnote).foregroundStyle(Theme.ink2)
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: columns), spacing: 10) {
                    ForEach(group.items) { item in
                        let owned = progress.owns(item)
                        VStack(spacing: 6) {
                            EventItemIcon(item: item, owned: owned).frame(width: 40, height: 40)
                            Text(owned ? item.name.local : "???").font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 6)
                                .frame(maxWidth: .infinity)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .frame(maxWidth: .infinity, minHeight: 88)
                        .background(group.keepsakes.contains(item.id) ? Theme.peach : Theme.card,
                                    in: RoundedRectangle(cornerRadius: 16))
                        .accessibilityElement(children: .ignore)
                        .accessibilityLabel(owned ? Text(item.name.local) : Text("Not found yet"))
                    }
                }
            }
        }
    }

    private struct FestivalGroup { var name: String; var items: [EventItem]; var keepsakes: Set<String> }

    private func festivalGroups(_ progress: EventProgress) -> [FestivalGroup] {
        let today = game.eventDay
        var groups: [FestivalGroup] = []
        for event in eventStore.events {
            let items = event.finds + (event.keepsake.map { [$0] } ?? [])
            let started = DayKey(event.start).map { $0 <= today } ?? false
            guard started || items.contains(where: progress.owns) else { continue }
            let name = event.name.local
            if let i = groups.firstIndex(where: { $0.name == name }) {
                for item in items where !groups[i].items.contains(where: { $0.id == item.id }) { groups[i].items.append(item) }
                if let k = event.keepsake { groups[i].keepsakes.insert(k.id) }
            } else {
                groups.append(FestivalGroup(name: name, items: items, keepsakes: Set(event.keepsake.map { [$0.id] } ?? [])))
            }
        }
        return groups
    }
}

/// A small pixel icon for each find.
struct FindIcon: View {
    var kind: FindKind
    var body: some View {
        Canvas { context, size in
            let s = size.width / 16
            for r in FindIcon.art(kind) {
                context.fill(Path(CGRect(x: CGFloat(r.x) * s, y: CGFloat(r.y) * s, width: CGFloat(r.w) * s, height: CGFloat(r.h) * s)),
                             with: .color(Color(hex: r.rgb)))
            }
        }
        .accessibilityHidden(true)
    }

    static func art(_ kind: FindKind) -> [PixelRect] {
        switch kind {
        case .fish: return [PixelRect(1, 5, 10, 6, 0x2F5F7A), PixelRect(2, 6, 8, 4, 0x6FB7E0), PixelRect(11, 4, 3, 8, 0x2F5F7A), PixelRect(3, 7, 1, 1, 0xFFFFFF)]
        case .yarn: return [PixelRect(3, 3, 10, 10, 0xD4537E), PixelRect(5, 5, 3, 3, 0xF4C0D1), PixelRect(8, 9, 4, 1, 0x993556)]
        case .leaf: return [PixelRect(5, 4, 6, 8, 0x639922), PixelRect(7, 2, 5, 5, 0x97C459), PixelRect(8, 11, 1, 4, 0x3B6D11)]
        case .flower: return [PixelRect(5, 3, 6, 6, 0xED93B1), PixelRect(7, 5, 2, 2, 0xF2C14E), PixelRect(7, 9, 2, 6, 0x639922)]
        case .wood: return [PixelRect(2, 5, 12, 6, 0x8A5A3A), PixelRect(2, 5, 12, 1, 0xA8744A), PixelRect(12, 6, 2, 4, 0xC99A6B)]
        case .stone: return [PixelRect(3, 6, 10, 7, 0x9A9890), PixelRect(5, 4, 6, 3, 0xB4B2A9), PixelRect(5, 8, 2, 1, 0xD3D1C7)]
        case .shell: return [PixelRect(4, 5, 8, 7, 0xF6C99A), PixelRect(5, 6, 1, 5, 0xE8A87C), PixelRect(8, 6, 1, 5, 0xE8A87C), PixelRect(6, 12, 4, 1, 0xE8A87C)]
        case .twig: return [PixelRect(3, 11, 10, 2, 0x8A5A3A), PixelRect(9, 7, 2, 4, 0x8A5A3A), PixelRect(5, 8, 2, 3, 0x6E4529)]
        case .lantern: return [PixelRect(5, 4, 6, 8, 0xE24B4A), PixelRect(6, 6, 4, 4, 0xF2C14E), PixelRect(7, 2, 2, 2, 0x3B2A2A)]
        case .goldenBell: return [PixelRect(5, 4, 6, 7, 0xF2C14E), PixelRect(4, 10, 8, 2, 0xBA7517), PixelRect(7, 12, 2, 2, 0xBA7517)]
        }
    }
}

/// Words from the core catalogue, through the String Catalog.
extension CatEntry {
    var localizedNote: String { String(localized: String.LocalizationValue(note)) }
    var localizedHint: String { String(localized: String.LocalizationValue(hint)) }
    var localizedStory: String { String(localized: String.LocalizationValue(story)) }
    var localizedKeepsake: String? { keepsake.map { String(localized: String.LocalizationValue($0.name)) } }

    /// The tile's line about her keepsake, as on the board (C1): "Left a bandana", "Left a tiara".
    var tileKeepsake: String? {
        guard var thing = localizedKeepsake else { return nil }
        if let range = thing.range(of: "'s ") { thing = String(thing[range.upperBound...]) }
        thing = thing.prefix(1).lowercased() + thing.dropFirst()
        let article = "aeiou".contains(thing.prefix(1)) ? "an" : "a"
        return String(localized: "Left \(article) \(thing)")
    }
    var localizedPlace: String? {
        guard case .resident(let place) = encounter else { return nil }
        return String(localized: String.LocalizationValue(place.name))
    }

    /// The full rule for meeting her, shown when you tap a cat you haven't met. Built from the encounter and
    /// the numbers in Core, so it always matches the rules. `reached`: exploring a resident's neighbourhood yet.
    func howToMeet(reached: Bool) -> String {
        switch encounter {
        case .firstGoal:
            return String(localized: "Follows your cat home the first day you reach your goal.")
        case .morningWalk(let steps):
            return String(localized: "Walk \(steps.formatted()) steps before \(CatCatalogue.morningBefore)am. Turns up within a few mornings.")
        case .bigDay:
            return String(localized: "Walk one and a half times your goal in a day. Turns up within a few big days.")
        case .weekendGoal:
            return String(localized: "Reach your goal on a Saturday or Sunday. Turns up within a few weekends.")
        case .landmark(let id):
            let place = TownMap.landmarks.first { $0.id == id }.map { String(localized: String.LocalizationValue($0.name)) }
                ?? String(localized: "a quiet corner of town")
            return String(localized: "Explore your town until you uncover \(place.lowercased()). Waiting there for you.")
        case .catParty:
            return String(localized: "Have three or more friends' cats over at once. Sometimes drops in.")
        case .resident:
            return reached
                ? String(localized: "Walk \(EncounterRules.residentMinSteps.formatted()) steps or more in a day. Turns up now and then.")
                : String(localized: "Explore further to reach this cat's neighbourhood.")
        case .regional:
            return String(localized: "Reach your goal on \(EncounterRules.regionalGoalDays) days. Comes looking for you soon after.")
        }
    }
}

/// A cat's page. Once you've met her: her story, what she's known for and what she left you.
/// Before that: her outline and exactly how to meet her. Her name, story and keepsake stay a surprise.
struct CatDetailView: View {
    @Environment(\.fold) private var fold
    @Environment(GameStore.self) private var game
    let entry: CatEntry
    var met = true
    var reached = true

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // As on the board (C2, Duo3): a big portrait on a soft blue card.
                CatPortrait(look: entry.look, scale: fold.isOpen ? 9 : 8)
                    .opacity(met ? 1 : 0.18)
                    .saturation(met ? 1 : 0)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(met ? Color(hex: 0xE3EDF6) : Theme.card, in: RoundedRectangle(cornerRadius: 20))
                    .accessibilityLabel(met ? Text(entry.name) : Text("A cat you haven't met yet"))
                if fold.isOpen {
                    // The navigation bar is hidden on the open Duo, so the name sits on the page.
                    HStack(alignment: .firstTextBaseline) {
                        Group { if met { Text(entry.name) } else { Text("Not met yet") } }
                            .font(.pixel(24)).foregroundStyle(Theme.ink)
                            .accessibilityAddTraits(.isHeader)
                        Spacer()
                        Text(kindLabel).font(.footnote.weight(.semibold)).foregroundStyle(Color(hex: 0xA3541F))
                    }
                }
                if met {
                    Text(entry.localizedStory).font(.body).foregroundStyle(Theme.ink2)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    Text(entry.localizedHint).font(.headline).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                    Text(entry.howToMeet(reached: reached)).font(.body).foregroundStyle(Theme.ink)
                        .fixedSize(horizontal: false, vertical: true)
                }
                VStack(spacing: 0) {
                    if met, let date = game.firstMet(entry.id) {
                        row(String(localized: "First met"), date.formatted(.dateTime.day().month(.wide)))
                    }
                    if met { row(String(localized: "How you met"), entry.localizedHint) }
                    if let place = entry.localizedPlace { row(String(localized: "Lives in"), place) }
                    if met, let keepsake = entry.localizedKeepsake {
                        row(String(localized: "Keepsake left for you"), keepsake)
                        if let id = entry.keepsake?.id {
                            row(String(localized: "Use it"), Outfit(rawValue: id) != nil
                                ? String(localized: "Wear it from Dress up")
                                : String(localized: "Place it from Decorate"))
                        }
                    } else if !met, entry.keepsake != nil {
                        row(String(localized: "Leaves you"), String(localized: "A surprise keepsake"))
                    }
                }
                .card()
            }
            .padding(16)
        }
        .background(Theme.cream)
        .boardTitle(met ? Text(entry.name) : Text("Not met yet"))
        .toolbar(fold.isOpen ? .hidden : .automatic, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }

    private var kindLabel: String {
        switch entry.encounter {
        case .resident: return String(localized: "Neighbourhood cat")
        case .regional: return String(localized: "Your regional cat")
        default: return String(localized: "Rare cat")
        }
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(Theme.ink2)
            Spacer(minLength: 12)
            Text(value).foregroundStyle(Theme.ink).fontWeight(.semibold).multilineTextAlignment(.trailing)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.subheadline)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

/// One souvenir: when it was first found, where, and how rare it is.
struct SouvenirDetailView: View {
    @Environment(\.fold) private var fold
    @Environment(GameStore.self) private var game
    let kind: FindKind

    var body: some View {
        let shelf = game.shelf
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                FindIcon(kind: kind).frame(width: 120, height: 120)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityHidden(true)
                VStack(spacing: 0) {
                    if let first = game.firstFound(kind) {
                        row(String(localized: "First found"), first.formatted(date: .long, time: .omitted))
                    }
                    row(String(localized: "Where \(game.catName) says"), kind.whereFound)
                    row(String(localized: "Rarity"), kind.isRare ? String(localized: "Rare") : String(localized: "Common"))
                    row(String(localized: "On your shelf"), shelf.count(of: kind).formatted())
                }
                .card()
            }
            .padding(16)
        }
        .background(Theme.cream)
        .boardTitle(Text(kind.localizedName))
        .toolbar(fold.isOpen ? .hidden : .automatic, for: .navigationBar)
        .navigationBarTitleDisplayMode(.inline)
    }

    private func row(_ label: String, _ value: String) -> some View {
        HStack(alignment: .firstTextBaseline) {
            Text(label).foregroundStyle(Theme.ink2)
            Spacer(minLength: 12)
            Text(value).foregroundStyle(Theme.ink).multilineTextAlignment(.trailing)
        }
        .font(.subheadline)
        .padding(.vertical, 10)
        .accessibilityElement(children: .combine)
    }
}

extension FindKind {
    /// Where the cat says it came from, in the cat's voice.
    var whereFound: String {
        switch self {
        case .fish: return String(localized: "By the pond near the playground")
        case .yarn: return String(localized: "Under a bench at the bus stop")
        case .leaf: return String(localized: "Drifting down from the big rain tree")
        case .flower: return String(localized: "Next to the community garden")
        case .wood: return String(localized: "From the pile behind the carpentry shop")
        case .stone: return String(localized: "Smooth, from the canal path")
        case .shell: return String(localized: "Washed up by the reservoir")
        case .twig: return String(localized: "Perfect for chewing, from the park")
        case .lantern: return String(localized: "Left over from the lantern festival")
        case .goldenBell: return String(localized: "Nobody knows. It just appeared")
        }
    }
}

/// One keepsake: what it is, who left it, and where it's used.
struct KeepsakeRow: View {
    @Environment(GameStore.self) private var game
    let keepsake: Keepsake
    let from: String

    var body: some View {
        HStack(spacing: 12) {
            icon.frame(width: 44, height: 44)
            VStack(alignment: .leading, spacing: 2) {
                Text(name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(use).font(.footnote).foregroundStyle(Theme.ink2)
            }
            Spacer(minLength: 0)
        }
        .padding(12)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
        .accessibilityElement(children: .combine)
    }

    private var name: String {
        if let outfit = Outfit(rawValue: keepsake.id) { return outfit.displayName }
        if let item = Furniture(rawValue: keepsake.id) { return item.localizedName }
        return keepsake.name
    }

    private var use: String {
        if Outfit(rawValue: keepsake.id) != nil {
            return String(localized: "From \(from). Wear it from Dress up.")
        }
        return String(localized: "From \(from). Place it in the living room from Decorate.")
    }

    @ViewBuilder private var icon: some View {
        if let outfit = Outfit(rawValue: keepsake.id) {
            PixelSprite(grid: SpriteGrids.sit, coat: game.player?.coat ?? .calico, scale: 2.4, outfits: [outfit])
        } else if let item = Furniture(rawValue: keepsake.id) {
            FurnitureIcon(item: item)
        }
    }
}
