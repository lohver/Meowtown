import SwiftUI
import MeowtownCore

/// Decorate the living room with furniture earned by walking. Cat furniture adds seats for visitors.
struct DecorateView: View {
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss

    var body: some View {
        let placed = game.placedFurniture
        let earned = game.earnedFurniture
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    RoomScene(room: .livingRoom, evening: game.isEvening, shelf: game.shelfKinds,
                              coat: game.player?.coat ?? .calico, pose: .sitting,
                              outfits: game.player?.outfitsWorn ?? [], furniture: placed, wall: game.player?.wall ?? .cream,
                              accessibilityText: Text(sceneText(placed)))
                    Text(seatLine).font(.subheadline).foregroundStyle(Theme.ink2)
                    LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
                        // Keepsakes only show once a cat has left them, so nothing gives away who you'll meet.
                        ForEach(Furniture.allCases.filter { !$0.isKeepsake || earned.contains($0) }, id: \.self) { item in
                            tile(item, isEarned: earned.contains(item), isPlaced: placed.contains(item))
                        }
                    }
                    Text("Walls").font(.headline).foregroundStyle(Theme.ink)
                    HStack(spacing: 10) {
                        ForEach(WallStyle.allCases, id: \.self) { style in
                            let on = (game.player?.wall ?? .cream) == style
                            Button { game.setWall(style) } label: {
                                RoundedRectangle(cornerRadius: 12)
                                    .fill(Color(hex: style.colours.wall))
                                    .overlay(HStack(spacing: 6) {
                                        ForEach(0..<3, id: \.self) { _ in Rectangle().fill(Color(hex: style.colours.stripe)).frame(width: 4) }
                                    })
                                    .frame(maxWidth: .infinity, minHeight: 56)
                                    .overlay(RoundedRectangle(cornerRadius: 12).strokeBorder(on ? Theme.ink : Theme.cardBorder, lineWidth: on ? 2 : 1))
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel(Text(style.localizedName))
                            .accessibilityAddTraits(on ? .isSelected : [])
                        }
                    }
                }
                .padding(16)
            }
            .background(Theme.cream)
            .boardTitle(Text("Decorate"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private var seatLine: String {
        String(localized: "Room for \(game.catName) and \(game.totalGuestSeats) guests in the house. Cat furniture adds seats for more visitors.")
    }

    private func sceneText(_ placed: [Furniture]) -> String {
        guard !placed.isEmpty else { return String(localized: "The living room, with nothing added yet") }
        return String(localized: "The living room with \(ListFormatter.localizedString(byJoining: placed.map { $0.localizedName.lowercased() }))")
    }

    private func tile(_ item: Furniture, isEarned: Bool, isPlaced: Bool) -> some View {
        Button {
            game.toggle(item)
            Haptics.tap()
        } label: {
            VStack(spacing: 6) {
                FurnitureIcon(item: item).frame(height: 44).opacity(isEarned ? 1 : 0.35)
                Text(item.localizedName).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                Text(isEarned ? item.detail : FurnitureRules.howToEarn(item))
                    .font(.caption).foregroundStyle(Theme.ink2).multilineTextAlignment(.center)
            }
            .frame(maxWidth: .infinity, minHeight: 112)
            .padding(8)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 16))
            .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(isPlaced ? Theme.ink : .clear, lineWidth: 2))
        }
        .buttonStyle(.plain)
        .disabled(!isEarned)
        .accessibilityLabel(Text(item.localizedName))
        .accessibilityValue(Text(isEarned ? (isPlaced ? "In the room" : "Put away") : "Locked. \(FurnitureRules.howToEarn(item))"))
    }
}

/// A piece of furniture's pixel art, cropped to itself.
struct FurnitureIcon: View {
    let item: Furniture

    var body: some View {
        Canvas { context, size in
            let rects = item.pixels
            let minX = rects.map(\.x).min() ?? 0, minY = rects.map(\.y).min() ?? 0
            let maxX = rects.map { $0.x + $0.w }.max() ?? 1, maxY = rects.map { $0.y + $0.h }.max() ?? 1
            let w = CGFloat(maxX - minX), h = CGFloat(maxY - minY)
            let s = min(size.width / w, size.height / h)
            let ox = (size.width - w * s) / 2, oy = (size.height - h * s) / 2
            for r in rects {
                context.fill(Path(CGRect(x: ox + CGFloat(r.x - minX) * s, y: oy + CGFloat(r.y - minY) * s,
                                         width: CGFloat(r.w) * s, height: CGFloat(r.h) * s)),
                             with: .color(Color(hex: r.rgb)))
            }
        }
        .accessibilityHidden(true)
    }
}

extension Furniture {
    var localizedName: String {
        switch self {
        case .windowPerch: return String(localized: "Window perch")
        case .lantern: return String(localized: "Lantern")
        case .fishTank: return String(localized: "Fish tank")
        case .catTree: return String(localized: "Cat tree")
        case .picnicBlanket: return String(localized: "Picnic blanket")
        case .noodleBowl: return String(localized: "Noodle bowl")
        case .fishCushion: return String(localized: "Fish cushion")
        case .bambooPlant: return String(localized: "Bamboo plant")
        case .kopiCup: return String(localized: "Kopi cup")
        case .travelBag: return String(localized: "Travel bag")
        case .smoothStone: return String(localized: "Smooth stone")
        }
    }

    var detail: String {
        if isKeepsake, let cat = CatCatalogue.all.first(where: { $0.keepsake?.id == rawValue }) {
            return String(localized: "From \(cat.name)")
        }
        switch seats {
        case 0: return String(localized: "Decoration")
        case 1: return String(localized: "+1 seat")
        default: return String(localized: "+\(seats) seats")
        }
    }
}

extension WallStyle {
    var localizedName: String {
        switch self {
        case .cream: return String(localized: "Cream walls")
        case .blue: return String(localized: "Blue walls")
        case .mint: return String(localized: "Mint walls")
        case .lilac: return String(localized: "Lilac walls")
        }
    }
}
