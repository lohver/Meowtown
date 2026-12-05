import SwiftUI
import MeowtownCore

/// Cats you've met and souvenirs Mochi has found.
struct CollectionView: View {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends
    @State private var tab = 0
    @Environment(\.fold) private var fold
    /// On the open Duo, what's shown beside the grid.
    @State private var selectedCat: String?
    @State private var selectedFind: FindKind?

    var body: some View {
        if fold.isOpen {
            // Open Duo: the grid on one side, the selected cat or souvenir on the other.
            HStack(alignment: .top, spacing: fold.foldWidth) {
                ScrollView { grid.padding(.leading, 16).padding(.vertical, 16) }
                    .frame(maxWidth: .infinity)
                detail.frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            }
            .background(Theme.cream)
        } else {
            ScrollView { grid.padding(16) }
                .background(Theme.cream)
        }
    }

    private var grid: some View {
        VStack(alignment: .leading, spacing: 14) {
            ScreenHeader(subtitle: String(localized: "Everything \(game.catName) found"), title: String(localized: "Collection")) { EmptyView() }
            Picker(String(localized: "Show"), selection: $tab) {
                Text("Cats (\(game.catsMet.count) of \(CatCatalogue.total))").tag(0)
                Text("Souvenirs (\(game.shelfKinds.count))").tag(1)
            }
            .pickerStyle(.segmented)
            if tab == 0 { cats } else { souvenirs }
        }
    }

    @ViewBuilder private var detail: some View {
        if tab == 1, let kind = selectedFind ?? FindKind.allCases.first(where: { game.shelf.count(of: $0) > 0 }) {
            SouvenirDetailView(kind: kind).id(kind)
        } else if tab == 0, let entry = CatCatalogue.entries.first(where: { $0.id == (selectedCat ?? firstMetCat) }) {
            CatDetailView(entry: entry).id(entry.id)
        } else {
            Text("Pick one to see its story.").font(.subheadline).foregroundStyle(Theme.ink2)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var firstMetCat: String? {
        CatCatalogue.entries.first { game.catsMet.contains($0.id) && $0.id != "you" }?.id
    }

    private var columns: Int { fold.isOpen ? 4 : 3 }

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

    private var cats: some View {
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
            ForEach(CatCatalogue.entries) { entry in
                let met = game.catsMet.contains(entry.id)
                let isYours = entry.id == "you"
                tile(isSelected: (selectedCat ?? firstMetCat) == entry.id, select: { selectedCat = entry.id },
                     detail: { CatDetailView(entry: entry) }) {
                VStack(spacing: 6) {
                    PixelSprite(grid: SpriteGrids.head, coat: isYours ? (game.player?.coat ?? .calico) : (met ? entry.coat : .white), scale: 5)
                        .opacity(met ? 1 : 0.25)
                    Text(isYours ? game.catName : (met ? entry.name : "???")).font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                    Text(met ? entry.note : entry.hint).font(.caption2).foregroundStyle(Theme.ink2)
                        .multilineTextAlignment(.center)
                        .fixedSize(horizontal: false, vertical: true)
                }
                .frame(maxWidth: .infinity, minHeight: 112)
                .padding(6)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                .accessibilityElement(children: .combine)
                }
                .buttonStyle(.plain)
                .disabled(!met || isYours)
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
                        Text("\(shelf.count(of: kind)), \(shelf.spares(of: kind)) spare").font(.caption2).foregroundStyle(Theme.ink2)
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
            } else {
                Text("Your shelf keeps one of each. Spares can go to friends or new rooms.")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
        }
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

/// The cats you can meet. Friends' cats join as you meet them; rare cats have their own conditions.
enum CatCatalogue {
    struct Entry: Identifiable {
        let id: String
        let name: String
        let coat: Coat
        let note: String
        let hint: String
        var story: String = ""
        var gift: String?
    }

    static let total = 40

    static let entries: [Entry] = [
        Entry(id: "you", name: String(localized: "Your cat"), coat: .calico, note: String(localized: "Your cat"), hint: ""),
        Entry(id: "biscuit", name: "Biscuit", coat: .tuxedo, note: String(localized: "Followed you home"), hint: String(localized: "Sometimes follows your cat home"),
              story: String(localized: "A stray tuxedo with a big appetite. Follows your cat home on good days and always finds the warmest seat.")),
        Entry(id: "drizzle", name: "Drizzle", coat: .grey, note: String(localized: "Rainy-day visitor"), hint: String(localized: "Shows up on rainy walks"),
              story: String(localized: "A grey tabby who only comes out when it rains. She loves puddles and the windowsill."),
              gift: String(localized: "Rain hat")),
        Entry(id: "duchess", name: "Duchess", coat: .white, note: String(localized: "Cat parties only"), hint: String(localized: "Appears after 15k steps"),
              story: String(localized: "Very grand and very fluffy. She only drops in on cat parties, and everyone there gets her in their collection.")),
        Entry(id: "kopi", name: "Kopi", coat: .brown, note: String(localized: "Community cat"), hint: String(localized: "Lives somewhere in your estate"),
              story: String(localized: "A community cat from your estate. The flat tip on his ear means he has been sterilised, so he can live safely in the neighbourhood.")),
        Entry(id: "night", name: "???", coat: .black, note: "", hint: String(localized: "Shows up on night walks")),
    ]
}

/// A cat you've met: their story and how to meet them.
struct CatDetailView: View {
    @Environment(\.fold) private var fold
    let entry: CatCatalogue.Entry

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                PixelSprite(grid: SpriteGrids.sit, coat: entry.coat, scale: 8)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 20)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityLabel(Text(entry.name))
                Text(entry.story).font(.body).foregroundStyle(Theme.ink)
                VStack(spacing: 0) {
                    row(String(localized: "Known for"), entry.note)
                    row(String(localized: "How to meet"), entry.hint)
                    if let gift = entry.gift { row(String(localized: "Gift to you"), gift) }
                }
                .card()
            }
            .padding(16)
        }
        .background(Theme.cream)
        .navigationTitle(Text(entry.name))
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
                    row(String(localized: "On your shelf"), String(localized: "\(shelf.count(of: kind)), \(shelf.spares(of: kind)) spare"))
                }
                .card()
                Text("Spares can go to friends or new rooms.")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
            .padding(16)
        }
        .background(Theme.cream)
        .navigationTitle(Text(kind.localizedName))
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
