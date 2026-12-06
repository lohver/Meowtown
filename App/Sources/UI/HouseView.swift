import SwiftUI
import MeowtownCore

/// The whole house as a dollhouse cutaway. Tap a room to go in; tap an empty plot to build it from finds.
struct HouseView: View {
    @Environment(GameStore.self) private var game
    @Dismiss private var dismiss
    var current: RoomKind
    var onPick: (RoomKind) -> Void
    @State private var building: RoomKind? = DemoOptions.screen == "buildRoom" ? .bathroom : nil
    /// On the open Duo a tapped room is previewed on the right first, as on the board (DuoB).
    @State private var preview: RoomKind?
    @Environment(\.fold) private var fold

    /// Room boxes on the 320 x 330 dollhouse grid.
    static let boxes: [RoomKind: CGRect] = [
        .bedroom: CGRect(x: 20, y: 98, width: 140, height: 86),
        .bathroom: CGRect(x: 162, y: 98, width: 140, height: 86),
        .livingRoom: CGRect(x: 20, y: 188, width: 140, height: 86),
        .kitchen: CGRect(x: 162, y: 188, width: 140, height: 86),
        .attic: CGRect(x: 110, y: 54, width: 100, height: 36),
    ]

    var body: some View {
        NavigationStack {
            Group {
                if fold.isOpen {
                    FoldColumns {
                        ScrollView { overview.padding(16) }
                    } trailing: {
                        ScrollView { previewPane.padding(16) }
                    }
                } else {
                    ScrollView { overview.padding(16) }
                }
            }
            .background(Theme.cream)
            .boardTitle(Text("\(game.catName)'s house"))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Room") { dismiss() }
                }
            }
            .navigationDestination(item: $building) { kind in
                BuildRoomView(kind: kind)
            }
        }
    }

    /// The selected room, large, with a way in.
    private var previewPane: some View {
        let room = preview ?? current
        return VStack(alignment: .leading, spacing: 14) {
            RoomScene(room: room, evening: game.isEvening, shelf: game.shelfKinds,
                      coat: game.player?.coat ?? .calico,
                      pose: room == game.mochiRoom ? game.mochiPose : .sitting,
                      outfits: game.player?.outfitsWorn ?? [],
                      furniture: room == .livingRoom ? game.placedFurniture : [],
                      wall: game.player?.wall ?? .cream,
                      showsCat: room == game.mochiRoom,
                      accessibilityText: Text(room.localizedName))
                .accessibilityIdentifier("roomScene")
            VStack(alignment: .leading, spacing: 4) {
                Text(room.localizedName).font(.headline).foregroundStyle(Theme.ink)
                Text("Tap another room to see it here.").font(.subheadline).foregroundStyle(Theme.ink2)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
            Button("Go to the \(room.localizedName.lowercased())") { onPick(room); dismiss() }
                .buttonStyle(PrimaryButtonStyle())
        }
    }

    private var overview: some View {
                VStack(alignment: .leading, spacing: 14) {
                    house
                    Label("Tap a room to go in. Tap an empty plot to build.", systemImage: "hand.tap")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                        .frame(maxWidth: .infinity)
                    VStack(alignment: .leading, spacing: 6) {
                        Text(roomsLine).font(.headline).foregroundStyle(Theme.ink)
                        Text("Each room adds seats for visiting cats.")
                            .font(.footnote).foregroundStyle(Theme.ink2)
                    }
                    .card()
                }
    }

    private var roomsLine: String {
        let count = game.rooms.count
        return count == 1
            ? String(localized: "1 room, \(game.totalGuestSeats) seats for visitors")
            : String(localized: "\(count) rooms, \(game.totalGuestSeats) seats for visitors")
    }

    private var house: some View {
        GeometryReader { geo in
            let s = geo.size.width / 320
            ZStack(alignment: .topLeading) {
                if let image = SceneCache.image(SceneArt.dollhouse, width: 320, height: SceneArt.dollhouseHeight) {
                    Image(decorative: image, scale: 1).interpolation(.none).resizable()
                        .frame(width: geo.size.width, height: geo.size.width * 330 / 320)
                }
                ForEach(RoomKind.allCases, id: \.self) { kind in
                    if let box = Self.boxes[kind] {
                        if game.rooms.contains(kind) {
                            roomButton(kind, box, s)
                        } else {
                            plotButton(kind, box, s)
                        }
                    }
                }
                if let box = Self.boxes[game.mochiRoom] {
                    PixelSprite(grid: game.mochiPose == .sleeping ? SpriteGrids.sleep : SpriteGrids.sit,
                                coat: game.player?.coat ?? .calico, scale: max(1, (1.6 * s).rounded(.down)),
                                outfits: game.player?.outfitsWorn ?? [],
                                outfitPose: game.mochiPose == .sleeping ? .lie : .sit)
                        .offset(x: (box.minX + (game.mochiRoom == .attic ? 34 : 56)) * s,
                                y: (box.maxY - (game.mochiRoom == .attic ? 24 : 40)) * s)
                        .allowsHitTesting(false)
                }
            }
        }
        .aspectRatio(320 / 330, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private func roomButton(_ kind: RoomKind, _ box: CGRect, _ s: CGFloat) -> some View {
        Button {
            if fold.isOpen { preview = kind } else { onPick(kind); dismiss() }
        } label: {
            ZStack(alignment: .topLeading) {
                // Rooms with no furniture drawn in the dollhouse art get their wall colour.
                if kind == .bathroom { Rectangle().fill(Color(hex: 0xDFF1EE)) }
                if kind == .attic { Rectangle().fill(Color(hex: 0xE9D2B0)) }
                Rectangle().fill(Color.clear).contentShape(Rectangle())
                Text(kind.localizedName)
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
        .accessibilityLabel(Text(kind == game.mochiRoom ? "\(kind.localizedName), \(game.catName) is here" : kind.localizedName))
    }

    private func plotButton(_ kind: RoomKind, _ box: CGRect, _ s: CGFloat) -> some View {
        let build = game.roomBuild(for: kind)
        return Button { building = kind } label: {
            VStack(spacing: 4) {
                Text("Build \(kind.localizedName.lowercased())")
                    .font(.pixel(11, relativeTo: .caption2)).foregroundStyle(Theme.ink2)
                if build.progress > 0 && kind != .attic {
                    Text("\(Int(build.progress * 100))% done").font(.caption2).foregroundStyle(Theme.ink2)
                }
            }
            .frame(width: box.width * s, height: box.height * s)
            .background(Color(hex: 0xFFF8EE))
            .overlay(Rectangle().strokeBorder(Theme.ink2, style: StrokeStyle(lineWidth: 2, dash: [6, 4])))
        }
        .offset(x: box.minX * s, y: box.minY * s)
        .accessibilityLabel(Text("Empty plot. Build a \(kind.localizedName.lowercased())."))
    }
}

/// Building a room: what it needs, what's been chipped in, and what it adds. No rush; it waits for you.
struct BuildRoomView: View {
    @Environment(GameStore.self) private var game
    let kind: RoomKind
    @State private var message: String?
    /// How many of each find you want to put in, chosen with the steppers (Alvin).
    @State private var amounts: [FindKind: Int] = [:]

    var body: some View {
        let build = game.roomBuild(for: kind)
        let built = game.rooms.contains(kind)
        let needs = (build.recipe?.needs ?? [:]).sorted { $0.key.rawValue < $1.key.rawValue }
        let shelf = game.shelf
        let canGive = needs.contains { build.stillNeeded($0.key) > 0 && shelf.available(of: $0.key) > 0 }

        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                Text(built ? "The \(kind.localizedName.lowercased()) is built" : "The \(kind.localizedName.lowercased())")
                    .font(.pixel(26)).foregroundStyle(Theme.ink)
                    .accessibilityAddTraits(.isHeader)
                VStack(spacing: 12) {
                    ForEach(needs, id: \.key) { find, total in
                        let given = total - build.stillNeeded(find)
                        let limit = min(build.stillNeeded(find), shelf.available(of: find))
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 12) {
                                FindIcon(kind: find).frame(width: 32, height: 32).accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(find.localizedName).font(.subheadline.weight(.semibold))
                                        Spacer()
                                        Text("\(given) of \(total)").font(.subheadline).foregroundStyle(Theme.ink2)
                                    }
                                    ProgressView(value: Double(given), total: Double(total)).tint(Theme.walk)
                                }
                                .foregroundStyle(Theme.ink)
                            }
                            .accessibilityElement(children: .combine)
                            if !built && build.stillNeeded(find) > 0 {
                                Stepper(value: Binding(get: { min(amounts[find] ?? 0, limit) }, set: { amounts[find] = $0 }),
                                        in: 0...max(0, limit)) {
                                    Text("Put in \(min(amounts[find] ?? 0, limit)). You have \(shelf.available(of: find)).")
                                        .font(.footnote).foregroundStyle(Theme.ink2)
                                }
                                .disabled(limit == 0)
                            }
                        }
                    }
                }
                .card()

                VStack(alignment: .leading, spacing: 6) {
                    Text("When it's built").font(.headline).foregroundStyle(Theme.ink)
                    Text(kind.whenBuilt(catName: game.catName, seats: RoomRecipes.guestSeats(for: kind)))
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .card()

                if let message {
                    Text(message).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                }

                if !built {
                    Text("Your own project. No rush, it waits for you.")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                    let chosen = needs.reduce(0) { $0 + min(amounts[$1.key] ?? 0, build.stillNeeded($1.key), shelf.available(of: $1.key)) }
                    Button(chosen == 1 ? String(localized: "Put in 1 find") : String(localized: "Put in \(chosen) finds")) {
                        chipIn(amounts)
                    }
                    .buttonStyle(PrimaryButtonStyle())
                    .disabled(chosen == 0)
                    .opacity(chosen == 0 ? 0.5 : 1)
                    Button("Put in everything it still needs") { chipIn(nil) }
                        .buttonStyle(SecondaryButtonStyle())
                        .disabled(!canGive)
                        .opacity(canGive ? 1 : 0.5)
                    if !canGive {
                        Text("Nothing to chip in yet.")
                            .font(.footnote).foregroundStyle(Theme.ink2)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.cream)
        .boardTitle(Text("Building a new room"))
        .navigationBarTitleDisplayMode(.inline)
    }

    private func chipIn(_ chosen: [FindKind: Int]?) {
        let used = game.chipIn(to: kind, amounts: chosen)
        amounts = [:]
        if game.rooms.contains(kind) {
            message = String(localized: "Done! The \(kind.localizedName.lowercased()) is ready for visitors.")
            Haptics.tap()
        } else if used.isEmpty {
            message = String(localized: "Nothing to chip in right now.")
        } else {
            let list = used.sorted { $0.key.rawValue < $1.key.rawValue }
                .map { "\($0.value) \($0.key.localizedName.lowercased())" }
            message = String(localized: "You chipped in \(ListFormatter.localizedString(byJoining: list)).")
        }
    }
}

extension RoomKind {
    var localizedName: String {
        switch self {
        case .livingRoom: return String(localized: "Living room")
        case .kitchen: return String(localized: "Kitchen")
        case .bedroom: return String(localized: "Bedroom")
        case .bathroom: return String(localized: "Bathroom")
        case .attic: return String(localized: "Attic")
        }
    }

    func whenBuilt(catName: String, seats: Int) -> String {
        let seatLine = seats == 1
            ? String(localized: "Adds 1 seat for visiting cats.")
            : String(localized: "Adds \(seats) seats for visiting cats.")
        switch self {
        case .livingRoom: return seatLine
        case .kitchen: return String(localized: "Cook treats from your finds and give them as gifts. ") + seatLine
        case .bedroom: return String(localized: "A soft bed for afternoon naps. ") + seatLine
        case .bathroom: return String(localized: "Bath time, and a mirror for trying on outfits. ") + seatLine
        case .attic: return String(localized: "A cosy spot under the roof for napping guests. ") + seatLine
        }
    }
}

extension FindKind {
    var localizedName: String {
        switch self {
        case .fish: return String(localized: "Fish")
        case .yarn: return String(localized: "Yarn")
        case .leaf: return String(localized: "Leaf")
        case .flower: return String(localized: "Flower")
        case .wood: return String(localized: "Wood")
        case .stone: return String(localized: "Stone")
        case .shell: return String(localized: "Shell")
        case .twig: return String(localized: "Twig")
        case .lantern: return String(localized: "Paper lantern")
        case .goldenBell: return String(localized: "Golden bell")
        }
    }
}
