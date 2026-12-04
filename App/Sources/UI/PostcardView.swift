import SwiftUI
import MeowtownCore

/// Today's postcard: your cat's day as a little card to share or keep. Shared only when you choose to.
struct PostcardView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.dismiss) private var dismiss
    @State private var image: Image?
    @State private var uiImage: UIImage?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    card
                    if let message { Text(message).font(.subheadline).foregroundStyle(Theme.ink2) }
                    if let image {
                        ShareLink(item: image, preview: SharePreview(Text(title), image: image)) {
                            Label("Share postcard", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    Button {
                        Task { if let uiImage { message = await PhotoSaver.save(uiImage) } }
                    } label: {
                        Label("Save image", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(uiImage == nil)
                }
                .padding(16)
            }
            .background(Theme.cream)
            .navigationTitle(Text("Today's postcard"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task { render() }
        }
    }

    private var card: some View {
        PostcardCard(title: title, catName: game.catName, coat: game.player?.coat ?? .calico,
                     steps: game.today.total, metres: game.today.metres, finds: game.todaysFinds)
    }

    private var title: String {
        game.goalReached ? String(localized: "\(game.catName)'s big day") : String(localized: "\(game.catName)'s day")
    }

    private func render() {
        let renderer = ImageRenderer(content: card.frame(width: 360))
        renderer.scale = 3
        guard let rendered = renderer.uiImage else {
            message = String(localized: "The postcard couldn't be made. Please try again.")
            return
        }
        uiImage = rendered
        image = Image(uiImage: rendered)
    }
}

struct PostcardCard: View {
    let title: String
    let catName: String
    let coat: Coat
    let steps: Int
    let metres: Int
    let finds: [FindKind]

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Canvas { context, size in
                let s = size.width / 160
                func rect(_ x: Double, _ y: Double, _ w: Double, _ h: Double, _ c: UInt32) {
                    context.fill(Path(CGRect(x: x * s, y: y * s, width: w * s, height: h * s)), with: .color(Color(hex: c)))
                }
                rect(0, 0, 160, 36, 0xF6C49E); rect(0, 36, 160, 26, 0xF2A784)
                rect(118, 18, 14, 14, 0xF2C14E)
                rect(0, 54, 60, 10, 0x639922); rect(100, 56, 60, 8, 0x639922)
                rect(0, 60, 160, 24, 0x97C459); rect(0, 84, 160, 8, 0xD9C3A0)
                for x in stride(from: 10.0, to: 160, by: 30) { rect(x, 87, 6, 1, 0xB89C74) }
                rect(0, 92, 160, 8, 0x97C459)
                rect(20, 20, 4, 34, 0x6E4529); rect(12, 14, 20, 12, 0x3B6D11)
            }
            .aspectRatio(160 / 100, contentMode: .fit)
            .overlay(alignment: .bottomLeading) {
                GeometryReader { geo in
                    let s = geo.size.width / 160
                    PixelSprite(grid: SpriteGrids.walk, coat: coat, scale: s * 1.2)
                        .offset(x: 60 * s, y: 66 * s)
                    HStack(spacing: 4 * s) {
                        ForEach(Array(finds.prefix(4).enumerated()), id: \.offset) { _, kind in
                            FindIcon(kind: kind).frame(width: 9 * s, height: 9 * s)
                        }
                    }
                    .offset(x: 100 * s, y: 74 * s)
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: 14))
            .accessibilityLabel(Text("\(catName) walking home at sunset"))

            Text(title).font(.pixel(22)).foregroundStyle(Theme.ink)
            HStack(alignment: .top, spacing: 24) {
                stat(steps.formatted(), String(localized: "steps"))
                stat((Double(metres) / 1_000).formatted(.number.precision(.fractionLength(1))) + " km", String(localized: "explored"))
                stat("\(finds.count)", finds.count == 1 ? String(localized: "find") : String(localized: "finds"))
            }
            if !finds.isEmpty {
                Text("Found \(ListFormatter.localizedString(byJoining: finds.map(\.withArticle))).")
                    .font(.subheadline).foregroundStyle(Theme.ink)
            }
            Label("Meowtown", systemImage: "pawprint.fill").font(.caption).foregroundStyle(Theme.ink2)
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20))
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
            Text(label).font(.caption).foregroundStyle(Theme.ink2)
        }
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Town postcard (X5)

/// Your town as a postcard: cropped to explored land, soft clouds round the edge, progress as the caption.
/// Friends' houses appear without names, so nobody is named on a picture they didn't agree to.
struct TownPostcardView: View {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends
    @Environment(\.dismiss) private var dismiss
    @State private var image: Image?
    @State private var uiImage: UIImage?
    @State private var message: String?

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    card
                    Text("Friends' names are left off.").font(.footnote).foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    if let message { Text(message).font(.subheadline).foregroundStyle(Theme.ink2) }
                    if let image {
                        ShareLink(item: image, preview: SharePreview(Text(title), image: image)) {
                            Label("Share postcard", systemImage: "square.and.arrow.up")
                        }
                        .buttonStyle(PrimaryButtonStyle())
                    }
                    Button {
                        Task { if let uiImage { message = await PhotoSaver.save(uiImage) } }
                    } label: {
                        Label("Save image", systemImage: "square.and.arrow.down")
                    }
                    .buttonStyle(SecondaryButtonStyle())
                    .disabled(uiImage == nil)
                }
                .padding(16)
            }
            .background(Theme.cream)
            .navigationTitle(Text("Town postcard"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .cancellationAction) { Button("Close") { dismiss() } } }
            .task { render() }
        }
    }

    private var title: String {
        if let name = game.player?.ownerName, !name.isEmpty { return String(localized: "\(name)'s Meowtown") }
        return String(localized: "Our Meowtown")
    }

    private var card: some View {
        TownPostcardCard(title: title, town: game.town, friendCount: friends.friends.count,
                         buildings: game.builtBuildings, coat: game.player?.coat ?? .calico)
    }

    private func render() {
        let renderer = ImageRenderer(content: card.frame(width: 360))
        renderer.scale = 3
        guard let rendered = renderer.uiImage else {
            message = String(localized: "The postcard couldn't be made. Please try again.")
            return
        }
        uiImage = rendered
        image = Image(uiImage: rendered)
    }
}

struct TownPostcardCard: View {
    let title: String
    let town: TownMap
    let friendCount: Int
    let buildings: [BuildingKind]
    let coat: Coat

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            GeometryReader { geo in
                let square = town.exploredSquare
                let tile = geo.size.width / CGFloat(square.side)
                ZStack(alignment: .topLeading) {
                    TownCanvas(town: town, tile: tile)
                        .frame(width: tile * CGFloat(TownMap.size), height: tile * CGFloat(TownMap.size))
                    roof(at: TownMap.homeTile, tile: tile, colour: Color(hex: 0xD85A30))
                    ForEach(0..<friendCount, id: \.self) { index in
                        let spot = TownMap.houseTile(forFriendAt: index)
                        if town.isUncovered(spot) { roof(at: spot, tile: tile, colour: Color(hex: 0x534AB7)) }
                    }
                    ForEach(buildings, id: \.self) { building in
                        if town.isUncovered(building.tile) {
                            Rectangle().fill(Color(hex: 0xFFF1DD))
                                .overlay(Rectangle().strokeBorder(Color(hex: 0x8A5A3A), lineWidth: 1))
                                .frame(width: tile * 1.4, height: tile)
                                .offset(x: CGFloat(building.tile.x) * tile, y: CGFloat(building.tile.y) * tile)
                        }
                    }
                }
                .offset(x: -CGFloat(square.x) * tile, y: -CGFloat(square.y) * tile)
            }
            .aspectRatio(1, contentMode: .fit)
            .clipped()
            // Soft clouds round the edge.
            .overlay {
                RoundedRectangle(cornerRadius: 18).strokeBorder(Color.white, lineWidth: 14).blur(radius: 6)
            }
            .clipShape(RoundedRectangle(cornerRadius: 18))
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text("Map of the explored town with \(friendCount) friends' houses"))

            Text(title).font(.pixel(22)).foregroundStyle(Theme.ink)
            Text(caption).font(.subheadline).foregroundStyle(Theme.ink)
            Label("Meowtown", systemImage: "pawprint.fill").font(.caption).foregroundStyle(Theme.ink2)
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20))
        .accessibilityElement(children: .contain)
        .accessibilityIdentifier("townPostcard")
    }

    private var caption: String {
        let places = town.foundLandmarks.count
        let explored = town.isAllExplored ? String(localized: "Every bit of land explored")
            : String(localized: "\(town.neighbourhood.percent)% of \(town.neighbourhood.name) explored")
        switch places {
        case 0: return explored + "."
        case 1: return String(localized: "\(explored), with 1 place found.")
        default: return String(localized: "\(explored), with \(places) places found.")
        }
    }

    private func roof(at spot: TownMap.Tile, tile: CGFloat, colour: Color) -> some View {
        VStack(spacing: 0) {
            Triangle().fill(colour).frame(width: tile * 1.4, height: tile * 0.6)
            Rectangle().fill(Color(hex: 0xFFF1DD)).frame(width: tile * 1.1, height: tile * 0.8)
        }
        .offset(x: CGFloat(spot.x) * tile - tile * 0.2, y: CGFloat(spot.y) * tile - tile * 0.4)
    }
}
