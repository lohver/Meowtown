import SwiftUI
import MeowtownCore

/// The whole house as a dollhouse cutaway. Tap a room to go in; tap an empty plot to see what it needs.
struct HouseView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.dismiss) private var dismiss
    var current: RoomKind
    var onPick: (RoomKind) -> Void
    @State private var plotInfo: PlotInfo?

    struct PlotInfo: Identifiable {
        let id: String
        let title: String
        let needs: String
    }

    /// Room boxes on the 320 x 330 dollhouse grid.
    private let boxes: [(RoomKind, CGRect)] = [
        (.bedroom, CGRect(x: 20, y: 98, width: 140, height: 86)),
        (.livingRoom, CGRect(x: 20, y: 188, width: 140, height: 86)),
        (.kitchen, CGRect(x: 162, y: 188, width: 140, height: 86)),
    ]
    private let plots: [(PlotInfo, CGRect)] = [
        (PlotInfo(id: "bathroom", title: String(localized: "Build a bathroom"), needs: String(localized: "Needs 30 wood and 20 stone. Adds 1 seat for visiting cats.")),
         CGRect(x: 162, y: 98, width: 140, height: 86)),
        (PlotInfo(id: "attic", title: String(localized: "Attic"), needs: String(localized: "Needs 40 wood. A cosy spot for napping guests.")),
         CGRect(x: 110, y: 54, width: 100, height: 36)),
    ]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    house
                    Label("Tap a room to go in. Tap an empty plot to build.", systemImage: "hand.tap")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 6) {
                        Text("\(game.rooms.count) rooms, \(game.totalGuestSeats) seats for visitors")
                            .font(.headline).foregroundStyle(Theme.ink)
                        Text("Every room is built from finds you walk for. Each one adds seats for visiting cats.")
                            .font(.footnote).foregroundStyle(Theme.ink2)
                    }
                    .card()
                }
                .padding(16)
            }
            .background(Theme.cream)
            .navigationTitle(Text("\(game.catName)'s house"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Room") { dismiss() }
                }
            }
            .alert(item: $plotInfo) { info in
                Alert(title: Text(info.title), message: Text(info.needs), dismissButton: .default(Text("OK")))
            }
        }
    }

    private var house: some View {
        GeometryReader { geo in
            let s = geo.size.width / 320
            ZStack(alignment: .topLeading) {
                if let image = SceneCache.image(SceneArt.dollhouse, width: 320, height: SceneArt.dollhouseHeight) {
                    Image(decorative: image, scale: 1).interpolation(.none).resizable()
                        .frame(width: geo.size.width, height: geo.size.width * 330 / 320)
                }
                ForEach(boxes.indices, id: \.self) { i in
                    let (kind, box) = boxes[i]
                    Button { onPick(kind); dismiss() } label: {
                        ZStack(alignment: .topLeading) {
                            Rectangle().fill(Color.clear).contentShape(Rectangle())
                            Text(kind.displayName)
                                .font(.pixel(11, relativeTo: .caption2))
                                .foregroundStyle(Theme.ink)
                                .padding(.horizontal, 4).padding(.vertical, 1)
                                .background(Color.white)
                                .padding(3)
                        }
                        .frame(width: box.width * s, height: box.height * s)
                        .overlay(Rectangle().strokeBorder(kind == current ? Theme.highlight : .clear, lineWidth: 3))
                    }
                    .offset(x: box.minX * s, y: box.minY * s)
                    .accessibilityLabel(Text(kind == game.mochiRoom ? "\(kind.displayName), \(game.catName) is here" : kind.displayName))
                }
                ForEach(plots.indices, id: \.self) { i in
                    let (info, box) = plots[i]
                    Button { plotInfo = info } label: {
                        VStack(spacing: 2) {
                            Text(info.title).font(.pixel(11, relativeTo: .caption2)).foregroundStyle(Theme.ink2)
                        }
                        .frame(width: box.width * s, height: box.height * s)
                        .overlay(Rectangle().strokeBorder(Theme.ink2, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
                    }
                    .offset(x: box.minX * s, y: box.minY * s)
                }
                if let box = boxes.first(where: { $0.0 == game.mochiRoom })?.1 {
                    PixelSprite(grid: game.mochiPose == .sleeping ? SpriteGrids.sleep : SpriteGrids.sit,
                                coat: game.player?.coat ?? .calico, scale: max(1, (1.6 * s).rounded(.down)),
                                outfits: game.mochiPose == .sleeping ? [] : (game.player?.outfitsWorn ?? []))
                        .offset(x: (box.minX + 56) * s, y: (box.maxY - 40) * s)
                        .allowsHitTesting(false)
                }
            }
        }
        .aspectRatio(320 / 330, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}
