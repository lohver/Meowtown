import SwiftUI
import MeowtownCore

/// The Town tab: a map that grows out from your house as you walk. Friends' houses sit around yours.
struct TownView: View {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends
    @State private var zoom: CGFloat = 1
    /// While pinching, the map is only scaled on screen (cheap and smooth) around the point between your fingers;
    /// when you let go it's redrawn at the new size and scrolled so that point stays put (Alvin: pinching was buggy,
    /// because redrawing the whole map on every finger movement jumped and stuttered).
    @State private var liveScale: CGFloat = 1
    @State private var pinchFocus: CGPoint?
    /// Where the zoom's focus lands in the redrawn map; the map scrolls to put it back under your fingers.
    @State private var focusMark: CGPoint = .zero
    @State private var mapOffset: CGPoint = .zero
    @State private var mapProxy: ScrollViewProxy?
    @State private var mapViewport: CGSize = .zero
    static let zoomRange: ClosedRange<CGFloat> = 0.6...2.5
    @State private var showingFriends = ["friends", "visit", "friendTown"].contains(DemoOptions.screen ?? "")
    @State private var addingFriend = false
    @State private var showingProjects = DemoOptions.screen == "projects"
    @State private var showingPostcard = DemoOptions.screen == "townPostcard"
    @Environment(\.fold) private var fold

    var body: some View {
        Group {
            if fold.isOpen { duoBody } else { phoneBody }
        }
        .modifier(TownDestinations(showingFriends: $showingFriends, showingProjects: $showingProjects,
                                   addingFriend: $addingFriend, showingPostcard: $showingPostcard))
    }

    /// The open Duo, as on the board (Duo5): the map fills the whole screen and the rest floats over it.
    /// Cards sit in either half, never on the fold; the map may cross it because it pans.
    private var duoBody: some View {
        let town = game.town
        let leadingWidth = max(0, fold.leadingWidth - 32)
        let trailingWidth = max(0, fold.trailingWidth - 32)
        return ZStack {
                // The map fills the whole screen, under the system bar too; cards float in each half.
                mapScroll(town).ignoresSafeArea()
                VStack(alignment: .leading, spacing: 12) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("\(town.neighbourhood.name), \(town.neighbourhood.percent)% explored")
                            .font(.footnote).foregroundStyle(Theme.ink2)
                        Text(townName).font(.pixel(26)).foregroundStyle(Theme.ink)
                    }
                    .padding(.horizontal, 18).padding(.vertical, 12)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityElement(children: .combine)
                    .accessibilityAddTraits(.isHeader)
                    if friends.friends.isEmpty { welcomeCard }
                    Spacer()
                    HStack(spacing: 10) {
                        friendsButton
                        projectsButton
                        Button { showingPostcard = true } label: {
                            Label("Share", systemImage: "square.and.arrow.up").frame(maxWidth: .infinity)
                        }
                        .buttonStyle(SecondaryButtonStyle())
                    }
                }
                .frame(width: leadingWidth, alignment: .leading)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                .padding(.leading, 16).padding(.vertical, 16)

                VStack(alignment: .trailing, spacing: 12) {
                    HeaderButtons()
                    let open = (game.player?.projects ?? []).filter { !$0.isFinished }
                    if !open.isEmpty {
                        VStack(alignment: .leading, spacing: 10) {
                            Text("Projects").font(.headline).foregroundStyle(Theme.ink)
                            ForEach(open.prefix(3)) { project in
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(projectTitle(project)).font(.subheadline).foregroundStyle(Theme.ink)
                                    ProgressView(value: Double(project.percentDone), total: 100).tint(Theme.walk)
                                }
                                .accessibilityElement(children: .ignore)
                                .accessibilityLabel(Text("\(projectTitle(project)), \(project.percentDone)% built"))
                            }
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(16)
                        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    }
                    VStack(alignment: .leading, spacing: 4) {
                        Group {
                            if town.isAllExplored { Text("Every bit of land is explored") } else { Text("Next area") }
                        }
                        .font(.headline).foregroundStyle(Theme.ink)
                        if !town.isAllExplored {
                            Text("\(town.stepsToNextArea.formatted()) steps until the clouds part again.")
                                .font(.subheadline).foregroundStyle(Theme.ink2)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(16)
                    .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
                    .accessibilityElement(children: .combine)
                    Spacer()
                    zoomButtons
                    Spacer()
                }
                .frame(width: min(trailingWidth, 340))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                .padding(.trailing, 16).padding(.top, 16).padding(.bottom, 80)
        }
        .background(Color(hex: 0xE9EEF6).ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }

    private func projectTitle(_ project: Project) -> String {
        let name = project.kind?.localizedName ?? project.building
        let others = project.builders.filter { $0 != "me" }.compactMap { friends.friend($0)?.name }
        guard let first = others.first else { return name }
        return others.count == 1 ? String(localized: "\(name) with \(first)")
                                 : String(localized: "\(name) with \(first) and others")
    }

    private var friendsButton: some View {
        Button { showingFriends = true } label: {
            Label("Friends", systemImage: "person.2").frame(maxWidth: .infinity)
        }
        .buttonStyle(SecondaryButtonStyle())
    }

    private var projectsButton: some View {
        Button { showingProjects = true } label: {
            Label("Projects", systemImage: "building.columns").frame(maxWidth: .infinity)
        }
        .buttonStyle(SecondaryButtonStyle())
    }

    private var welcomeCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Welcome to the neighbourhood! Add friends and their houses will appear around yours. Walk and the clouds will clear.")
                .font(.subheadline).foregroundStyle(Theme.ink)
            Button("Add a friend") { addingFriend = true }.buttonStyle(PrimaryButtonStyle())
        }
        .card()
    }

    private var phoneBody: some View {
        let town = game.town
        return ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeader(subtitle: String(localized: "\(town.neighbourhood.name), \(town.neighbourhood.percent)% explored"),
                             title: townName) { EmptyView() }
                // As on the board (M1): Friends, Projects, and sharing as a small round button.
                HStack(spacing: 10) {
                    friendsButton
                    projectsButton
                    shareIconButton
                }
                map(town)
                if let project = (game.player?.projects ?? []).first(where: { !$0.isFinished }) {
                    projectCard(project)
                }
                if friends.friends.isEmpty { welcomeCard }
                Label(town.isAllExplored ? String(localized: "Every bit of land is explored.")
                                         : String(localized: "Walk to clear more clouds. \(town.stepsToNextArea.formatted()) steps to the next area."),
                      systemImage: "pawprint")
                    .font(.footnote).foregroundStyle(Theme.ink2)
                if !town.foundLandmarks.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Places you've found").font(.headline).foregroundStyle(Theme.ink)
                        ForEach(town.foundLandmarks, id: \.id) { place in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(place.name).font(.subheadline.weight(.semibold)).foregroundStyle(Theme.ink)
                                Text(place.story).font(.footnote).foregroundStyle(Theme.ink2)
                            }
                            .accessibilityElement(children: .combine)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .card()
                }
            }
            .padding(16)
        }
        .background(Theme.cream)
    }

    private var shareIconButton: some View {
        Button { showingPostcard = true } label: {
            Image(systemName: "square.and.arrow.up")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(Theme.ink)
                .frame(width: Theme.buttonHeight, height: Theme.buttonHeight)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 16))
                .overlay(RoundedRectangle(cornerRadius: 16).strokeBorder(Theme.cardBorder, lineWidth: 1.5))
        }
        .accessibilityLabel(Text("Share your town"))
    }

    /// The shared building in progress, under the map (M1): who it's with, how far along, what it still needs.
    private func projectCard(_ project: Project) -> some View {
        let needs = FindKind.allCases.compactMap { kind -> String? in
            let n = project.stillNeeded(kind)
            return n > 0 ? "\(n) \(kind.localizedName.lowercased())" : nil
        }
        return Button { showingProjects = true } label: {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(projectTitle(project)).font(.headline).foregroundStyle(Theme.ink)
                    Spacer()
                    Text("\(project.percentDone)%").font(.subheadline).foregroundStyle(Theme.ink2)
                }
                ProgressView(value: Double(project.percentDone), total: 100).tint(Theme.project)
                if !needs.isEmpty {
                    Text("Still needs \(needs.formatted(.list(type: .and))).")
                        .font(.footnote).foregroundStyle(Theme.ink2)
                        .multilineTextAlignment(.leading)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .card()
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Opens projects"))
    }

    private var townName: String {
        if let name = game.player?.ownerName, !name.isEmpty { return String(localized: "\(name)'s Meowtown") }
        return String(localized: "Your Meowtown")
    }

    private func map(_ town: TownMap) -> some View {
        ZStack(alignment: .bottomTrailing) {
            mapScroll(town)
                .frame(height: 340)
                .clipShape(RoundedRectangle(cornerRadius: 18))
            zoomButtons.padding(10)
        }
    }

    private var zoomButtons: some View {
        VStack(spacing: 8) {
            zoomButton("plus", String(localized: "Zoom in")) { setZoom(zoom + 0.25, focus: viewportCentre) }
            zoomButton("minus", String(localized: "Zoom out")) { setZoom(zoom - 0.25, focus: viewportCentre) }
        }
    }

    /// The board (Duo5) shows the town large on the open Duo.
    private var baseTile: CGFloat { fold.isOpen ? 40 : 16 }
    private var viewportCentre: CGPoint { CGPoint(x: mapViewport.width / 2, y: mapViewport.height / 2) }

    /// The content point under a point of the visible map, and the unit point it is in the scrolled content.
    private func pinchAnchor(_ focus: CGPoint, side: CGFloat) -> UnitPoint {
        let width = max(mapViewport.width, side), height = max(mapViewport.height, side)
        guard width > 0, height > 0 else { return .center }
        return UnitPoint(x: (mapOffset.x + focus.x) / width, y: (mapOffset.y + focus.y) / height)
    }

    /// Zooms to a new level keeping the map point under `focus` (a point in the visible map) where it is.
    private func setZoom(_ target: CGFloat, focus: CGPoint, proxy: ScrollViewProxy? = nil) {
        let new = min(Self.zoomRange.upperBound, max(Self.zoomRange.lowerBound, target))
        let ratio = new / zoom
        let oldSide = baseTile * zoom * CGFloat(TownMap.size)
        let newSide = oldSide * ratio
        func margin(_ side: CGFloat, _ length: CGFloat) -> CGFloat { max(0, (length - side) / 2) }
        func moved(_ offset: CGFloat, _ f: CGFloat, _ length: CGFloat) -> CGFloat {
            (offset + f - margin(oldSide, length)) * ratio + margin(newSide, length)
        }
        var change = Transaction()
        change.disablesAnimations = true
        withTransaction(change) {
            focusMark = CGPoint(x: moved(mapOffset.x, focus.x, mapViewport.width),
                                y: moved(mapOffset.y, focus.y, mapViewport.height))
            zoom = new
            liveScale = 1
            pinchFocus = nil
        }
        guard let proxy = proxy ?? mapProxy, mapViewport.width > 0, mapViewport.height > 0 else { return }
        let anchor = UnitPoint(x: focus.x / mapViewport.width, y: focus.y / mapViewport.height)
        // Scroll once the map has its new size: the focus mark goes back under the same point of the screen.
        Task { @MainActor in withTransaction(change) { proxy.scrollTo("zoomFocus", anchor: anchor) } }
    }

    private func mapScroll(_ town: TownMap) -> some View {
        let tile: CGFloat = baseTile * zoom
        let side = tile * CGFloat(TownMap.size)
        return ScrollViewReader { proxy in
        ScrollView([.horizontal, .vertical], showsIndicators: false) {
                ZStack(alignment: .topLeading) {
                    TownCanvas(town: town, tile: tile)
                        .frame(width: side, height: side)
                    house(at: TownMap.myHouseTile, tile: tile, roof: Color(hex: 0xD85A30), label: String(localized: "You"),
                          coat: game.player?.coat ?? .calico, isHome: !game.isRunningNow,
                          spoken: game.isRunningNow ? Text("Your house. \(game.catName) is out exploring.") : Text("Your house. \(game.catName) is home."))
                    ForEach(game.builtBuildings, id: \.self) { building in
                        if town.isUncovered(building.tile) {
                            VStack(spacing: 1) {
                                BuildingArt(kind: building).frame(width: tile * 2.4)
                                Text(building.localizedName)
                                    .font(.pixel(max(8, tile * 0.5)))
                                    .foregroundStyle(Theme.ink)
                                    .padding(.horizontal, 3)
                                    .background(Color.white)
                            }
                            .offset(x: CGFloat(building.tile.x) * tile - tile * 0.7, y: CGFloat(building.tile.y) * tile - tile * 0.6)
                            .accessibilityElement(children: .ignore)
                            .accessibilityLabel(Text("\(building.localizedName), built with friends"))
                        }
                    }
                    ForEach(Array(friends.friends.enumerated()), id: \.element.id) { index, friend in
                        let spot = TownMap.houseTile(forFriendAt: index)
                        if town.isUncovered(spot) {
                            house(at: spot, tile: tile, roof: roofColour(index), label: friend.name, coat: friend.coat,
                                  isHome: friend.status.activity == .atHome,
                                  spoken: Text("\(friend.name)'s house. \(friend.statusLine(friendName: { friends.friend($0)?.catName }))."))
                        }
                    }
                }
                .frame(width: side, height: side)
                // On a wide screen the map is smaller than the view; keep it centred and fill around it with clouds.
                .containerRelativeFrame([.horizontal, .vertical]) { length, _ in max(length, side) }
                .background(Color(hex: 0xE9EEF6))
                .overlay(alignment: .topLeading) {
                    Color.clear.frame(width: 1, height: 1)
                        .offset(x: focusMark.x, y: focusMark.y)
                        .id("zoomFocus")
                        .accessibilityHidden(true)
                }
                // How far the map is scrolled, read from where its top-left corner sits in the scroll view.
                .onGeometryChange(for: CGPoint.self) { $0.frame(in: .named("townMap")).origin } action: { origin in
                    mapOffset = CGPoint(x: -origin.x, y: -origin.y)
                }
                .scaleEffect(liveScale, anchor: pinchFocus.map { pinchAnchor($0, side: side) } ?? .center)
            }
            .coordinateSpace(.named("townMap"))
            .defaultScrollAnchor(.center)
            .onGeometryChange(for: CGSize.self) { $0.size } action: { mapViewport = $0 }
            .onAppear { mapProxy = proxy }
            // Pinch to zoom, as well as the + and - buttons (Alvin).
            .simultaneousGesture(MagnifyGesture()
                .onChanged { value in
                    if pinchFocus == nil { pinchFocus = value.startLocation }
                    let target = min(Self.zoomRange.upperBound, max(Self.zoomRange.lowerBound, zoom * value.magnification))
                    liveScale = target / zoom
                }
                .onEnded { value in
                    setZoom(zoom * value.magnification, focus: pinchFocus ?? value.startLocation, proxy: proxy)
                })
            .accessibilityElement(children: .contain)
            .accessibilityLabel(Text("Town map. \(town.neighbourhood.percent)% of \(town.neighbourhood.name) explored."))
        }
    }

    /// A house on the map, drawn as on the board. Windows are lit when that cat is home, with her face in one.
    private func house(at spot: TownMap.Tile, tile: CGFloat, roof: Color, label: String, coat: Coat,
                       isHome: Bool, spoken: Text) -> some View {
        TownHouse(roof: roof, coat: coat, isHome: isHome, label: label, width: tile * 2.2)
            .offset(x: CGFloat(spot.x) * tile - tile * 0.6, y: CGFloat(spot.y) * tile - tile * 1.6)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(spoken)
    }

    private func roofColour(_ index: Int) -> Color { TownHouse.roofColour(index) }

    private func zoomButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon).font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                .frame(width: Theme.touch, height: Theme.touch)
                .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 12))
        }
        .accessibilityLabel(Text(label))
    }
}

/// Where the town's buttons lead, shared by the phone and open Duo layouts.
private struct TownDestinations: ViewModifier {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends
    @Binding var showingFriends: Bool
    @Binding var showingProjects: Bool
    @Binding var addingFriend: Bool
    @Binding var showingPostcard: Bool

    func body(content: Content) -> some View {
        content
        .navigationDestination(isPresented: $showingFriends) {
            if DemoOptions.screen == "friendTown" {
                FriendTownView(friendID: DemoOptions.value(after: "-visitFriend") ?? "jamie")
            } else if DemoOptions.screen == "visit" {
                VisitView(friendID: DemoOptions.value(after: "-visitFriend") ?? "jamie")
            } else {
                FriendsListView()
            }
        }
        .navigationDestination(isPresented: $showingProjects) { ProjectsView() }
        .sheet(isPresented: $addingFriend) { AddFriendView() }
        .sheet(isPresented: $showingPostcard) { TownPostcardView() }
        .sheet(isPresented: Binding(get: { friends.justOpened != nil }, set: { if !$0 { friends.justOpened = nil } })) {
            if let project = friends.justOpened {
                ProjectOpenedView(project: project).presentationDetents([.medium])
                    .presentationBackground(Theme.cream)
            }
        }
        .sheet(isPresented: Binding(get: { !game.pendingLand.isEmpty }, set: { if !$0 { game.pendingLand = [] } })) {
            if let place = game.pendingLand.first {
                NewLandView(place: place) { game.pendingLand.removeFirst() }
                    .presentationDetents([.medium, .large])
                    .presentationBackground(Theme.cream)
            }
        }
    }
}

struct Triangle: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.maxY))
        p.closeSubpath()
        return p
    }
}

/// Grass, roads, landmarks and clouds, drawn once per state.
struct TownCanvas: View {
    let town: TownMap
    let tile: CGFloat

    var body: some View {
        Canvas { context, _ in
            for y in 0..<TownMap.size {
                for x in 0..<TownMap.size {
                    let t = TownMap.Tile(x, y)
                    let r = CGRect(x: CGFloat(x) * tile, y: CGFloat(y) * tile, width: tile, height: tile)
                    if town.isUncovered(t) {
                        context.fill(Path(r), with: .color(Color(hex: (x + y) % 2 == 0 ? 0xA8D58A : 0x9FCF80)))
                        if x == TownMap.roadColumn || y == TownMap.roadRow {
                            context.fill(Path(r.insetBy(dx: x == TownMap.roadColumn ? tile * 0.2 : 0,
                                                        dy: y == TownMap.roadRow ? tile * 0.2 : 0)),
                                         with: .color(Color(hex: 0xD9C4A3)))
                        }
                    }
                }
            }
            // Landmarks spread over a few tiles, so they go on after all the grass.
            for place in TownMap.landmarks where town.isUncovered(place.tile) {
                let r = CGRect(x: CGFloat(place.tile.x) * tile, y: CGFloat(place.tile.y) * tile, width: tile, height: tile)
                drawLandmark(place.id, in: r, context: context)
            }
            // Clouds go on top, as on the board: soft tones, a white puff here and there, a shaded underside
            // where cloud meets land, and edges that spill a little over the grass.
            let k = tile / 16
            func px(_ r: CGRect, _ dx: CGFloat, _ dy: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: UInt32) {
                context.fill(Path(CGRect(x: r.minX + dx * k, y: r.minY + dy * k, width: w * k, height: h * k)), with: .color(Color(hex: c)))
            }
            for y in 0..<TownMap.size {
                for x in 0..<TownMap.size where town.isCloud(x, y) {
                    let r = CGRect(x: CGFloat(x) * tile, y: CGFloat(y) * tile, width: tile, height: tile)
                    context.fill(Path(r), with: .color(Color(hex: (x * 5 + y * 3) % 4 != 0 ? 0xE9EEF6 : 0xF1F4F9)))
                    if (x * 3 + y * 7) % 5 == 0 {
                        px(r, 3, 4, 9, 4, 0xFFFFFF); px(r, 5, 2, 5, 2, 0xFFFFFF)
                    }
                    if !town.isCloud(x, y + 1) { px(r, 0, 13, 16, 3, 0xD6DEEA); px(r, 3, 16, 10, 3, 0xE9EEF6) }
                    if !town.isCloud(x, y - 1) { px(r, 2, -3, 12, 3, 0xF6F8FB) }
                    if !town.isCloud(x - 1, y) { px(r, -3, 3, 3, 10, 0xEEF2F8) }
                    if !town.isCloud(x + 1, y) { px(r, 16, 3, 3, 10, 0xEEF2F8) }
                }
            }
        }
        .accessibilityHidden(true)
    }

    /// Landmarks as on the board (M1): drawn across a few tiles around their spot, in 16-pixel tile units.
    private func drawLandmark(_ id: String, in r: CGRect, context: GraphicsContext) {
        let k = tile / 16
        func px(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: UInt32) {
            context.fill(Path(CGRect(x: r.minX + x * k, y: r.minY + y * k, width: w * k, height: h * k)), with: .color(Color(hex: c)))
        }
        switch id {
        case "pond":
            px(-16, -8, 48, 26, 0x85B7EB); px(-12, -12, 40, 4, 0x85B7EB); px(-10, -4, 16, 5, 0xB5D4F4)
            px(-16, 18, 48, 2, 0x378ADD); px(14, 4, 6, 3, 0xE8873A)   // a fish
        case "grove":
            for (dx, dy) in [(-14, -6), (2, -10), (16, -4), (-6, 8), (10, 8)] as [(CGFloat, CGFloat)] {
                px(dx + 6, dy + 14, 4, 14, 0x6E4529); px(dx, dy, 16, 16, 0x3B6D11); px(dx + 3, dy - 4, 10, 8, 0x639922)
            }
        case "hills":
            px(-16, 2, 52, 18, 0xB4B2A9); px(-6, -10, 32, 14, 0xD3D1C7); px(4, -18, 14, 10, 0x888780)
            px(-10, 12, 6, 4, 0x888780); px(22, 10, 5, 3, 0x888780)
        default:   // the community garden
            px(-12, 2, 40, 14, 0x8A5A3A)
            for (i, c) in [UInt32(0xF4C0D1), 0xF2C14E, 0xED93B1, 0xFFFFFF, 0xF4C0D1].enumerated() {
                px(CGFloat(-9 + i * 8), 0, 4, 4, c); px(CGFloat(-8 + i * 8), 4, 2, 6, 0x639922)
            }
        }
    }
}

/// A walk uncovered a new place.
struct NewLandView: View {
    @Environment(GameStore.self) private var game
    let place: TownMap.Landmark
    let done: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("New land found!").font(.pixel(26)).foregroundStyle(Theme.ink)
                .accessibilityAddTraits(.isHeader)
            Text(place.name).font(.title3.weight(.semibold)).foregroundStyle(Theme.ink)
            Text(place.story).font(.subheadline).foregroundStyle(Theme.ink2)
            HStack(spacing: 16) {
                ForEach(place.finds, id: \.self) { find in
                    HStack(spacing: 6) {
                        FindIcon(kind: find).frame(width: 24, height: 24)
                        Text(find.localizedName).font(.subheadline).foregroundStyle(Theme.ink)
                    }
                }
            }
            Button("Explore it", action: done).buttonStyle(PrimaryButtonStyle())
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.cream)
    }
}

// MARK: - A friend's town (Q2) and helping them explore (M6)

struct FriendTownView: View {
    @Environment(GameStore.self) private var game
    @Environment(FriendsStore.self) private var friends
    let friendID: String

    var body: some View {
        if let friend = friends.friend(friendID) {
            let town = TownMap(areas: friend.townAreas ?? 0)
            let tile: CGFloat = 14
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("\(town.neighbourhood.name), \(town.neighbourhood.percent)% explored")
                        .font(.subheadline).foregroundStyle(Theme.ink2)
                    ScrollView([.horizontal, .vertical], showsIndicators: false) {
                        ZStack(alignment: .topLeading) {
                            TownCanvas(town: town, tile: tile)
                                .frame(width: tile * CGFloat(TownMap.size), height: tile * CGFloat(TownMap.size))
                            TownHouse(roof: Color(hex: 0x534AB7), coat: friend.coat, isHome: friend.status.activity == .atHome,
                                      label: friend.name, width: tile * 2.2)
                                .offset(x: CGFloat(TownMap.myHouseTile.x) * tile - tile * 0.6, y: CGFloat(TownMap.myHouseTile.y) * tile - tile * 1.6)
                                .accessibilityHidden(true)
                        }
                    }
                    .defaultScrollAnchor(.center)
                    .frame(height: 320)
                    .clipShape(RoundedRectangle(cornerRadius: 18))
                    .accessibilityLabel(Text("\(friend.name)'s town, \(town.neighbourhood.percent)% of \(town.neighbourhood.name) explored"))

                    if game.town.isAllExplored {
                        let helping = game.player?.helpingFriendID == friend.id
                        VStack(alignment: .leading, spacing: 8) {
                            Text(helping ? String(localized: "\(game.catName) is helping \(friend.name) explore.")
                                         : String(localized: "There's no new land in your town. Your walks can clear \(friend.name)'s clouds instead, and they keep what's uncovered."))
                                .font(.subheadline).foregroundStyle(Theme.ink)
                            Button(helping ? String(localized: "Stop helping") : String(localized: "Help \(friend.name) explore")) {
                                game.setHelping(helping ? nil : friend.id)
                            }
                            .buttonStyle(helping ? AnyButtonStyle(SecondaryButtonStyle()) : AnyButtonStyle(PrimaryButtonStyle()))
                        }
                        .card()
                    }
                }
                .padding(16)
            }
            .background(Theme.cream)
            .boardTitle(Text("\(friend.name)'s town"))
            .navigationBarTitleDisplayMode(.inline)
        }
    }
}

/// Lets a button switch between two styles.
struct AnyButtonStyle: ButtonStyle {
    private let make: (Configuration) -> AnyView
    init<S: ButtonStyle>(_ style: S) { make = { AnyView(style.makeBody(configuration: $0)) } }
    func makeBody(configuration: Configuration) -> some View { make(configuration) }
}

/// The board's town house in pixels: a roof in the owner's colour, two windows, a door with a brass knob.
/// The windows glow when that cat is home, and her face shows in the right one; dark when she's out or asleep.
struct TownHouse: View {
    /// Each friend's roof colour, the same on the map and the postcard.
    static func roofColour(_ index: Int) -> Color {
        [Color(hex: 0x534AB7), Color(hex: 0x185FA5), Color(hex: 0x3B6D11), Color(hex: 0x0F6E56), Color(hex: 0x993556)][index % 5]
    }

    let roof: Color
    let coat: Coat
    let isHome: Bool
    let label: String?
    let width: CGFloat

    var body: some View {
        let k = width / 76   // the board draws the house on a 76 by 84 grid, roof included
        VStack(spacing: 1) {
            ZStack(alignment: .topLeading) {
                Canvas { context, _ in
                    func rect(_ x: CGFloat, _ y: CGFloat, _ w: CGFloat, _ h: CGFloat, _ c: Color) {
                        context.fill(Path(CGRect(x: x * k, y: y * k, width: w * k, height: h * k)), with: .color(c))
                    }
                    rect(6, 28, 64, 56, Color(hex: 0xFFF1DD))
                    var roofPath = Path()
                    roofPath.move(to: CGPoint(x: 0, y: 30 * k))
                    roofPath.addLine(to: CGPoint(x: 76 * k, y: 30 * k))
                    roofPath.addLine(to: CGPoint(x: 38 * k, y: 0))
                    roofPath.closeSubpath()
                    context.fill(roofPath, with: .color(roof))
                    rect(31, 56, 14, 28, Color(hex: 0x8A5A3A))
                    rect(41, 68, 2, 2, Color(hex: 0xF2C14E))
                    let glass = isHome ? Color(hex: 0xF6D77A) : Color(hex: 0x5F6B7A)
                    rect(12, 40, 14, 12, glass); rect(50, 40, 14, 12, glass)
                    rect(18, 40, 2, 12, Color(hex: 0x8A5A3A)); rect(56, 40, 2, 12, Color(hex: 0x8A5A3A))
                }
                if isHome {
                    PixelSprite(grid: SpriteGrids.head, coat: coat, scale: 1.5 * k)
                        .offset(x: 50 * k, y: 42 * k)
                }
            }
            .frame(width: 76 * k, height: 84 * k)
            if let label {
                Text(label)
                    .font(.pixel(max(8, 9 * k * 1.4)))
                    .foregroundStyle(Theme.ink)
                    .padding(.horizontal, 3)
                    .background(Color.white)
            }
        }
    }
}

/// Each building as drawn on the board (32 by 20 pixels).
struct BuildingArt: View {
    let kind: BuildingKind

    var body: some View {
        Canvas { context, size in
            let k = size.width / 32
            for r in Self.art(kind) {
                context.fill(Path(CGRect(x: CGFloat(r.x) * k, y: CGFloat(r.y) * k, width: CGFloat(r.w) * k, height: CGFloat(r.h) * k)),
                             with: .color(Color(hex: r.rgb)))
            }
        }
        .aspectRatio(32 / 20, contentMode: .fit)
        .accessibilityHidden(true)
    }

    static func art(_ kind: BuildingKind) -> [PixelRect] {
        switch kind {
        case .park:
            return [PixelRect(0, 12, 32, 8, 0x97C459), PixelRect(8, 13, 14, 4, 0x85B7EB), PixelRect(3, 6, 2, 8, 0x6E4529),
                    PixelRect(0, 0, 8, 7, 0x3B6D11), PixelRect(26, 14, 3, 3, 0xED93B1)]
        case .cafe:
            return [PixelRect(4, 6, 24, 14, 0xFFF1DD), PixelRect(2, 3, 28, 4, 0xE24B4A), PixelRect(6, 4, 4, 2, 0xFFFFFF),
                    PixelRect(14, 4, 4, 2, 0xFFFFFF), PixelRect(22, 4, 4, 2, 0xFFFFFF), PixelRect(13, 12, 6, 8, 0x8A5A3A),
                    PixelRect(6, 9, 5, 4, 0xF6D77A)]
        case .fountain:
            return [PixelRect(4, 14, 24, 6, 0xC9C6BB), PixelRect(6, 15, 20, 3, 0x85B7EB), PixelRect(14, 4, 4, 11, 0xC9C6BB),
                    PixelRect(11, 1, 10, 3, 0x85B7EB)]
        case .catTreePlaza:
            return [PixelRect(6, 2, 20, 4, 0xC99A6B), PixelRect(14, 6, 4, 12, 0xA8744A), PixelRect(8, 10, 16, 3, 0xC99A6B),
                    PixelRect(4, 18, 24, 2, 0x8A5A3A)]
        case .hawkerCentre:
            return [PixelRect(0, 3, 32, 4, 0x1D9E75), PixelRect(2, 7, 28, 13, 0xFFF1DD), PixelRect(3, 8, 7, 2, 0xE24B4A),
                    PixelRect(12, 8, 8, 2, 0xF2C14E), PixelRect(22, 8, 7, 2, 0x85B7EB), PixelRect(4, 15, 6, 2, 0x8A5A3A),
                    PixelRect(13, 15, 6, 2, 0x8A5A3A), PixelRect(22, 15, 6, 2, 0x8A5A3A), PixelRect(14, 1, 4, 2, 0x1D9E75)]
        }
    }
}
