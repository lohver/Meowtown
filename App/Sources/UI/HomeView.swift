import SwiftUI
import MeowtownCore

/// Home: the room you're looking at, today's steps, the room bar and the walk card.
struct HomeView: View {
    @Environment(GameStore.self) private var game
    @State private var viewing: RoomKind?
    @State private var showingHouse = DemoOptions.screen == "house" || DemoOptions.screen == "buildRoom"
    @State private var actionsOpen = DemoOptions.screen == "tapMochi"
    @State private var showingPlay = false
    @State private var showingDressUp = DemoOptions.screen == "dressUp"
    @State private var showingPhoto = false
    @State private var showingMe = DemoOptions.screen == "me"
    @State private var showingCosy = DemoOptions.screen == "cosy"
    @State private var showingDiary = DemoOptions.screen == "diary"
    @State private var showingDecorate = DemoOptions.screen == "decorate"
    @State private var showingKitchen = DemoOptions.screen == "kitchen"
    @State private var showingGuestBook = DemoOptions.screen == "guestBook"
    @State private var showingPostcard = DemoOptions.screen == "postcard"
    @State private var showingActivity = DemoOptions.screen == "activity"
    @Environment(FriendsStore.self) private var friends
    @State private var bubble = ""

    var body: some View {
        let mochiRoom = game.mochiRoom
        let current = viewing ?? mochiRoom
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                ScreenHeader(subtitle: stepsLine, title: current.displayName, onBell: { showingActivity = true }, onMe: { showingMe = true }) {
                    Image(systemName: "pawprint.fill").imageScale(.small).accessibilityHidden(true)
                }
                ZStack(alignment: .topTrailing) {
                    RoomScene(room: current, evening: game.isEvening, shelf: game.shelfKinds,
                              coat: game.player?.coat ?? .calico,
                              pose: current == mochiRoom ? game.mochiPose : .sitting,
                              outfits: game.player?.outfitsWorn ?? [],
                              furniture: current == .livingRoom ? game.placedFurniture : [],
                              wall: game.player?.wall ?? .cream,
                              corkboardNotes: friends.corkboard.count,
                              onCorkboard: { showingGuestBook = true },
                              guests: current == .livingRoom ? friends.visitors.map(\.coat) : [],
                              showsCat: current == mochiRoom,
                              accessibilityText: sceneDescription(current: current, mochiRoom: mochiRoom))
                        .accessibilityIdentifier("roomScene")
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
                    if current == .livingRoom {
                        Button { showingDecorate = true } label: {
                            Image(systemName: "sofa")
                                .font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                                .frame(width: Theme.touch, height: Theme.touch)
                                .background(Color.white.opacity(0.88), in: Circle())
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel(Text("Decorate"))
                    }
                    if current == .kitchen {
                        Button { showingKitchen = true } label: {
                            Image(systemName: "frying.pan")
                                .font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                                .frame(width: Theme.touch, height: Theme.touch)
                                .background(Color.white.opacity(0.88), in: Circle())
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .accessibilityLabel(Text("Cook treats"))
                    }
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
                    switch game.dayState {
                    case .noSteps: NoStepsCard()
                    case .zoomies: ZoomiesCard()
                    case .restDay(let streakSafe):
                        WalkCard()
                        RestDayCard(streakSafe: streakSafe)
                    case .normal: WalkCard()
                    case .goalReached:
                        WalkCard()
                        Button("Make today's postcard") { showingPostcard = true }
                            .buttonStyle(PrimaryButtonStyle())
                    }
                    if let home = friends.welcomeHome {
                        WelcomeHomeCard(friend: home.friend, souvenir: home.souvenir)
                    }
                    ForEach(friends.visitors) { VisitorCard(visitor: $0) }
                    if game.isDayOne {
                        ColinWelcome()
                    } else if current == mochiRoom {
                        Label("Tap \(game.catName) to pet or play", systemImage: "hand.tap")
                            .font(.footnote).foregroundStyle(Theme.ink2).frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(16)
        }
        .background(Theme.cream)
        .refreshable { await game.refresh() }
        .sheet(isPresented: Binding(get: { !game.pendingFinds.isEmpty }, set: { if !$0 { game.pendingFinds = [] } })) {
            FindCelebration(finds: game.pendingFinds, catName: game.catName, coat: game.player?.coat ?? .calico) {
                game.pendingFinds = []
            }
            .presentationDetents([.medium])
        }
        .sheet(isPresented: $showingPostcard) { PostcardView() }
        .sheet(isPresented: $showingDecorate) {
            DecorateView()
        }
        .sheet(isPresented: $showingKitchen) { KitchenView() }
        .sheet(isPresented: $showingHouse) {
            HouseView(current: current) { viewing = $0 }
        }
        .sheet(isPresented: $showingPlay) { PlayView() }
        .sheet(isPresented: $showingDressUp) { DressUpView() }
        .sheet(isPresented: $showingPhoto) { PhotoWithMochiView() }
        .fullScreenCover(isPresented: $showingCosy) { CosyModeView() }
        .navigationDestination(isPresented: $showingMe) { MeView() }
        .navigationDestination(isPresented: $showingDiary) { DiaryView() }
        .navigationDestination(isPresented: $showingGuestBook) { GuestBookView() }
        .navigationDestination(isPresented: $showingActivity) { ActivityView() }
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
        game.goalLine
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
                Text(game.dayState == .goalReached ? "Goal reached" : "Today's walk").font(.headline).foregroundStyle(Theme.ink)
                Spacer()
                Text(game.goalLine)
                    .font(.subheadline).foregroundStyle(Theme.ink2)
            }
            ProgressView(value: game.goalProgress)
                .tint(Theme.walk)
                .accessibilityHidden(true)
            Text(nextLine).font(.footnote).foregroundStyle(Theme.ink2)
            if case .restDay = game.dayState {
                Text("A quieter day. That's fine.").font(.footnote).foregroundStyle(Theme.ink2)
            }
            if game.isDayOne {
                Text("We set a gentle first goal from your recent walking. You can change it any time in Me.")
                    .font(.footnote).foregroundStyle(Theme.ink2)
            }
        }
        .card()
        .accessibilityElement(children: .combine)
    }

    private var nextLine: String {
        guard let next = game.nextFind else {
            return String(localized: "Goal reached. \(game.catName) came home with a surprise.")
        }
        let left = max(0, next.steps - game.stepsForFinds).formatted()
        if let reward = next.reward {
            return String(localized: "\(left) steps until \(game.catName) finds \(reward.withArticle).")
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

/// One celebration for everything Mochi brought back since you last looked.
struct FindCelebration: View {
    let finds: [NewFind]
    let catName: String
    let coat: Coat
    let done: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            PixelSprite(grid: SpriteGrids.walk, coat: coat, scale: 6)
            Text(title).font(.pixel(24)).foregroundStyle(Theme.ink).multilineTextAlignment(.center)
            HStack(spacing: 14) {
                ForEach(finds) { find in
                    VStack(spacing: 4) {
                        if let kind = find.kind {
                            FindIcon(kind: kind).frame(width: 36, height: 36)
                            Text(kind.displayName).font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
                        } else {
                            Image(systemName: "gift").font(.title2).foregroundStyle(Theme.walk).frame(width: 36, height: 36)
                            Text("Surprise").font(.caption.weight(.semibold)).foregroundStyle(Theme.ink)
                        }
                        Text("\(find.atSteps.formatted()) steps").font(.caption2).foregroundStyle(Theme.ink2)
                    }
                    .accessibilityElement(children: .combine)
                }
            }
            Button("Put it on the shelf", action: done).buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream)
    }

    private var title: String {
        if finds.count == 1, let kind = finds[0].kind {
            return String(localized: "\(catName) found \(kind.withArticle)!")
        }
        if finds.count == 1 { return String(localized: "\(catName) brought home a surprise!") }
        return String(localized: "\(catName) brought home \(finds.count) things!")
    }
}

extension FindKind {
    /// "a fish", "an old lantern"
    var withArticle: String {
        switch self {
        case .yarn: return String(localized: "a ball of yarn")
        case .wood: return String(localized: "some wood")
        default: break
        }
        let name = displayName.lowercased()
        return "aeiou".contains(name.first ?? "x") ? String(localized: "an \(name)") : String(localized: "a \(name)")
    }
}

/// Colin's welcome on the first day, while the shelf is still empty.
struct ColinWelcome: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        let possessive = (game.player?.sex ?? .ratherNotSay).possessive
        HStack(alignment: .top, spacing: 12) {
            PixelSprite(grid: SpriteGrids.colinHead, coat: .ginger, scale: 4)
                .frame(width: 44, height: 44)
                .background(Theme.cream, in: RoundedRectangle(cornerRadius: 12))
                .accessibilityHidden(true)
            Text(game.shelfKinds.isEmpty
                 ? String(localized: "Welcome home, \(game.catName)! \(possessive.prefix(1).uppercased() + possessive.dropFirst()) shelf is empty for now. Every find you walk for goes up there.")
                 : String(localized: "Welcome home, \(game.catName)! Your walk today already filled a spot on \(possessive) shelf. Every find you walk for goes up there."))
                .font(.subheadline).foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)
        }
        .card()
        .accessibilityElement(children: .combine)
        .accessibilityLabel(Text("Colin says: Welcome home, \(game.catName). Every find you walk for goes on the shelf."))
    }
}

/// Nothing has come through from Health by late morning. Apple doesn't say if access was refused, so this helps either way.
struct NoStepsCard: View {
    @Environment(\.openURL) private var openURL

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("We can't see any steps yet").font(.headline).foregroundStyle(Theme.ink)
            Text("If you've walked today, Meowtown may not have access to Apple Health.")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            Text("Open the Health app, tap your picture, then Apps, then Meowtown, and turn on Steps.")
                .font(.subheadline).foregroundStyle(Theme.ink2)
            Button("Open the Health app") {
                if let url = URL(string: "x-apple-health://") { openURL(url) }
            }
            .buttonStyle(SecondaryButtonStyle())
        }
        .card()
    }
}

/// Running right now: the zoomies. Running steps count double for finds.
struct ZoomiesCard: View {
    @Environment(GameStore.self) private var game

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Zoomies! Running steps count double for \(game.catName)'s finds.")
                .font(.pixel(17, relativeTo: .headline)).foregroundStyle(Theme.ink)
            HStack(alignment: .firstTextBaseline) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Running today").font(.caption).foregroundStyle(Theme.ink2)
                    Text("\(game.today.running.formatted()) steps").font(.title3.weight(.bold)).foregroundStyle(Theme.ink)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 2) {
                    Text("Today").font(.caption).foregroundStyle(Theme.ink2)
                    Text(game.goalLine).font(.subheadline).foregroundStyle(Theme.ink)
                }
            }
            ProgressView(value: game.goalProgress).tint(Theme.walk)
        }
        .card()
        .accessibilityElement(children: .combine)
    }
}

/// A quiet day, without guilt.
struct RestDayCard: View {
    @Environment(GameStore.self) private var game
    let streakSafe: Bool

    var body: some View {
        let possessive = (game.player?.sex ?? .ratherNotSay).possessive
        VStack(alignment: .leading, spacing: 6) {
            Text("\(game.catName) is having a lazy day too").font(.headline).foregroundStyle(Theme.ink)
            Text(streakSafe
                 ? String(localized: "Your streak is safe. Rest days don't break it, and nothing in \(possessive) room goes away. Tomorrow is a fresh start.")
                 : String(localized: "Nothing in \(possessive) room goes away. Tomorrow is a fresh start."))
                .font(.subheadline).foregroundStyle(Theme.ink2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .card()
    }
}
