import SwiftUI
import MeowtownCore

/// Cats you've met and souvenirs Mochi has found.
struct CollectionView: View {
    @Environment(GameStore.self) private var game
    @State private var tab = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeader(subtitle: String(localized: "Everything \(game.catName) found"), title: String(localized: "Collection")) { EmptyView() }
                Picker(String(localized: "Show"), selection: $tab) {
                    Text("Cats (\(game.catsMet.count) of \(CatCatalogue.total))").tag(0)
                    Text("Souvenirs (\(game.shelfKinds.count))").tag(1)
                }
                .pickerStyle(.segmented)
                if tab == 0 { cats } else { souvenirs }
            }
            .padding(16)
        }
        .background(Theme.cream)
    }

    private var cats: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
            ForEach(CatCatalogue.entries) { entry in
                let met = game.catsMet.contains(entry.id)
                let isYours = entry.id == "you"
                VStack(spacing: 6) {
                    PixelSprite(grid: SpriteGrids.head, coat: isYours ? (game.player?.coat ?? .calico) : (met ? entry.coat : .white), scale: 5)
                        .opacity(met ? 1 : 0.25)
                    Text(isYours ? game.catName : (met ? entry.name : "???")).font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                    Text(met ? entry.note : entry.hint).font(.caption2).foregroundStyle(Theme.ink2)
                        .multilineTextAlignment(.center).lineLimit(2)
                }
                .frame(maxWidth: .infinity, minHeight: 112)
                .padding(6)
                .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                .accessibilityElement(children: .combine)
            }
        }
    }

    private var souvenirs: some View {
        let shelf = game.shelf
        return VStack(alignment: .leading, spacing: 10) {
            LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 3), spacing: 10) {
                ForEach(FindKind.allCases.filter { shelf.count(of: $0) > 0 }, id: \.self) { kind in
                    VStack(spacing: 6) {
                        FindIcon(kind: kind).frame(width: 40, height: 40)
                        Text(kind.displayName).font(.footnote.weight(.semibold)).foregroundStyle(Theme.ink)
                        Text("\(shelf.count(of: kind)), \(shelf.spares(of: kind)) spare").font(.caption2).foregroundStyle(Theme.ink2)
                    }
                    .frame(maxWidth: .infinity, minHeight: 100)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
                    .accessibilityElement(children: .combine)
                }
            }
            if shelf.counts.isEmpty {
                Text("\(game.catName)'s shelf is empty for now. Every walk brings something back.")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            } else {
                Text("Your shelf always keeps one of each. Spares can go to projects or friends.")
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
    }

    static let total = 40

    static let entries: [Entry] = [
        Entry(id: "you", name: String(localized: "Your cat"), coat: .calico, note: String(localized: "Your cat"), hint: ""),
        Entry(id: "biscuit", name: "Biscuit", coat: .tuxedo, note: String(localized: "Followed you home"), hint: String(localized: "Sometimes follows Mochi home")),
        Entry(id: "drizzle", name: "Drizzle", coat: .grey, note: String(localized: "Rainy-day visitor"), hint: String(localized: "Shows up on rainy walks")),
        Entry(id: "duchess", name: "Duchess", coat: .white, note: String(localized: "Cat parties only"), hint: String(localized: "Appears after 15k steps")),
        Entry(id: "kopi", name: "Kopi", coat: .brown, note: String(localized: "Community cat"), hint: String(localized: "Lives somewhere in your estate")),
        Entry(id: "night", name: "???", coat: .black, note: "", hint: String(localized: "Shows up on night walks")),
    ]
}
