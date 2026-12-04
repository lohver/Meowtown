import SwiftUI
import MeowtownCore

/// Home: the room you're looking at, today's steps, the room bar and the walk card.
struct HomeView: View {
    @Environment(GameStore.self) private var game
    @State private var viewing: RoomKind?
    @State private var showingHouse = DemoOptions.screen == "house"
    @State private var actionsOpen = DemoOptions.screen == "tapMochi"
    @State private var showingPlay = false
    @State private var showingDressUp = DemoOptions.screen == "dressUp"
    @State private var showingPhoto = false
    @State private var showingMe = DemoOptions.screen == "me"
    @State private var showingCosy = DemoOptions.screen == "cosy"
    @State private var showingDiary = DemoOptions.screen == "diary"
    @State private var bubble = ""

    var body: some View {
        let mochiRoom = game.mochiRoom
        let current = viewing ?? mochiRoom
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeader(subtitle: stepsLine, title: current.displayName, onMe: { showingMe = true }) {
                    Image(systemName: "pawprint.fill").imageScale(.small).accessibilityHidden(true)
                }
                ZStack(alignment: .topTrailing) {
                    RoomScene(room: current, evening: game.isEvening, shelf: game.shelfKinds,
                              coat: game.player?.coat ?? .calico,
                              pose: current == mochiRoom ? game.mochiPose : .sitting,
                              outfits: game.player?.outfitsWorn ?? [],
                              showsCat: current == mochiRoom,
                              accessibilityText: sceneDescription(current: current, mochiRoom: mochiRoom))
                        .onTapGesture { if current == mochiRoom { openActions() } }
                        .gesture(DragGesture(minimumDistance: 30).onEnded { value in
                            if !actionsOpen { swipe(value.translation.width, from: current) }
                        })
                        .accessibilityAddTraits(current == mochiRoom ? .isButton : [])
                        .accessibilityHint(current == mochiRoom ? Text("Opens things to do with \(game.catName)") : Text(""))
                    Button { showingCosy = true } label: {
                        Image(systemName: "arrow.up.left.and.arrow.down.right")
                            .font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                            .frame(width: Theme.touch, height: Theme.touch)
                            .background(Color.white.opacity(0.88), in: Circle())
                    }
                    .padding(10)
                    .accessibilityLabel(Text("Cosy mode, full screen"))
                }
                RoomBar(rooms: game.rooms, current: Binding(get: { current }, set: { viewing = $0 }),
                        mochiRoom: mochiRoom, catName: game.catName) { showingHouse = true }
                if let error = game.loadError {
                    ErrorCard(message: error) { Task { await game.refresh() } }
                }
                if actionsOpen {
                    ActionBar(message: $bubble, onPlay: { showingPlay = true }, onDressUp: { showingDressUp = true },
                              onPhoto: { showingPhoto = true }, onClose: { withAnimation { actionsOpen = false } })
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    WalkCard()
                    if current == mochiRoom {
                        Label("Tap \(game.catName) to pet or play", systemImage: "hand.tap")
                            .font(.footnote).foregroundStyle(Theme.ink2).frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.cream)
        .refreshable { await game.refresh() }
        .sheet(item: Binding(get: { game.pendingFinds.first }, set: { _ in
            if !game.pendingFinds.isEmpty { game.pendingFinds.removeFirst() }
        })) { find in
            FindCelebration(find: find, catName: game.catName, coat: game.player?.coat ?? .calico)
                .presentationDetents([.medium])
        }
        .sheet(isPresented: $showingHouse) {
            HouseView(current: current) { viewing = $0 }
        }
        .sheet(isPresented: $showingPlay) { PlayView() }
        .sheet(isPresented: $showingDressUp) { DressUpView() }
        .sheet(isPresented: $showingPhoto) { PhotoWithMochiView() }
        .fullScreenCover(isPresented: $showingCosy) { CosyModeView() }
        .navigationDestination(isPresented: $showingMe) { MeView() }
        .navigationDestination(isPresented: $showingDiary) { DiaryView() }
        .onAppear { if actionsOpen && bubble.isEmpty { bubble = greeting } }
    }

    private func openActions() {
        bubble = greeting
        withAnimation(.spring(duration: 0.3)) { actionsOpen = true }
    }

    private var greeting: String {
        String(localized: "\(game.catName) looks up at you and blinks slowly.")
    }

    private var stepsLine: String {
        String(localized: "\(game.today.total.formatted()) of \(game.goal.target.formatted()) steps")
    }

    private func sceneDescription(current: RoomKind, mochiRoom: RoomKind) -> Text {
        if current == mochiRoom {
            return Text("\(game.catName) is in the \(current.displayName.lowercased()).")
        }
        return Text("The \(current.displayName.lowercased()). \(game.catName) is in the \(mochiRoom.displayName.lowercased()).")
    }

    private func swipe(_ dx: CGFloat, from current: RoomKind) {
        guard let i = game.rooms.firstIndex(of: current) else { return }
        let next = dx < 0 ? i + 1 : i - 1
        if game.rooms.indices.contains(next) {
            withAnimation(.easeInOut(duration: 0.2)) { viewing = game.rooms[next] }
        }
    }
}

struct WalkCard: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text("Today's walk").font(.headline).foregroundStyle(Theme.ink)
                Spacer()
                Text("\(game.today.total.formatted()) of \(game.goal.target.formatted())")
                    .font(.subheadline).foregroundStyle(Theme.ink2)
            }
            ProgressView(value: game.goalProgress)
                .tint(Theme.walk)
                .accessibilityLabel(Text("Progress to today's goal"))
            Text(nextLine).font(.footnote).foregroundStyle(Theme.ink2)
        }
        .card()
    }

    private var nextLine: String {
        guard let next = game.nextFind else {
            return String(localized: "Goal reached. \(game.catName) came home with a surprise.")
        }
        let left = max(0, next.steps - game.stepsForFinds).formatted()
        if let reward = next.reward {
            return String(localized: "\(left) steps until \(game.catName) finds a \(reward.displayName.lowercased()).")
        }
        return String(localized: "\(left) steps to the surprise.")
    }
}

struct ErrorCard: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text(message).font(.subheadline).foregroundStyle(Theme.ink)
            Spacer(minLength: 0)
            Button("Try again", action: retry)
                .font(.subheadline.weight(.semibold))
                .frame(minHeight: Theme.touch)
        }
        .card()
    }
}

struct FindCelebration: View {
    let find: NewFind
    let catName: String
    let coat: Coat

    var body: some View {
        VStack(spacing: 16) {
            PixelSprite(grid: SpriteGrids.walk, coat: coat, scale: 6)
            Text(title).font(.pixel(24)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            Text("At \(find.atSteps.formatted()) steps").foregroundStyle(Theme.ink2)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream)
        .accessibilityElement(children: .combine)
    }

    private var title: String {
        if let kind = find.kind {
            return String(localized: "\(catName) found a \(kind.displayName.lowercased())!")
        }
        return String(localized: "\(catName) brought home a surprise!")
    }
}
