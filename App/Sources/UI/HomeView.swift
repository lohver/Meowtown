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
    @Environment(EventStore.self) private var events
    @State private var bubble = ""

    @Environment(\.fold) private var fold

    var body: some View {
        let mochiRoom = game.mochiRoom
        let current = viewing ?? mochiRoom
        ScrollView {
            if fold.isOpen {
                openDuo(current: current, mochiRoom: mochiRoom)
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    ScreenHeader(subtitle: stepsLine, title: current.displayName,
                                 onBell: { showingActivity = true }, onMe: { showingMe = true }) {
                        Image(systemName: "pawprint.fill").imageScale(.small).accessibilityHidden(true)
                    }
                    roomView(current, mochiRoom: mochiRoom)
                    RoomBar(rooms: game.rooms, current: Binding(get: { current }, set: { viewing = $0 }),
                            mochiRoom: mochiRoom, catName: game.catName) { showingHouse = true }
                    dayCards
                    friendCards(current: current, mochiRoom: mochiRoom)
                }
                .padding(16)
            }
        }
        .background(Theme.cream)
        .refreshable { await game.refresh() }
        .sheet(isPresented: Binding(get: { !game.pendingFinds.isEmpty }, set: { if !$0 { game.pendingFinds = [] } })) {
            FindCelebration(finds: game.pendingFinds, catName: game.catName, coat: game.player?.coat ?? .calico) {
                game.pendingFinds = []
            }
            .presentationDetents([.medium])
                    .presentationBackground(Theme.cream)
        }
        // A cat met on today's walk, after finds and any keepsake.
        .sheet(item: Binding(get: { game.pendingFinds.isEmpty && game.pendingKeepsake == nil ? game.pendingMetCat : nil },
                             set: { if $0 == nil { game.pendingMetCat = nil } })) { entry in
            MetCatCelebration(entry: entry) { game.pendingMetCat = nil }
                .presentationBackground(Theme.cream)
        }
        // An event keepsake gets its own moment, after any finds have been celebrated.
        .sheet(item: Binding(get: { game.pendingFinds.isEmpty ? game.pendingKeepsake : nil },
                             set: { if $0 == nil { game.pendingKeepsake = nil } })) { keepsake in
            KeepsakeCelebration(keepsake: keepsake, catName: game.catName, progress: game.eventProgress, today: game.eventDay) {
                game.pendingKeepsake = nil
            }
            .presentationBackground(Theme.cream)
        }
        .panelSheet(isPresented: $showingPostcard) { PostcardView() }
        .panelSheet(isPresented: $showingDecorate) {
            DecorateView()
        }
        .panelSheet(isPresented: $showingKitchen) { KitchenView() }
        .wholeScreenOnDuo(isPresented: $showingHouse) {
            HouseView(current: current) { viewing = $0 }
        }
        .panelSheet(isPresented: $showingPlay) { PlayView() }
        .wholeScreenOnDuo(isPresented: $showingDressUp) { DressUpView() }
        .panelSheet(isPresented: $showingPhoto) { PhotoWithMochiView() }
        .fullScreenCover(isPresented: $showingCosy) { CosyModeView() }
        .navigationDestination(isPresented: $showingMe) { MeView() }
        .navigationDestination(isPresented: $showingDiary) { DiaryView() }
        .navigationDestination(isPresented: $showingGuestBook) { GuestBookView() }
        .navigationDestination(isPresented: $showingActivity) { ActivityView() }
        .onAppear { if actionsOpen && bubble.isEmpty { bubble = greeting } }
    }

    // MARK: - Pieces shared by the phone and the open Duo

    private func roomView(_ room: RoomKind, mochiRoom: RoomKind, joined: Bool = false) -> some View {
        ZStack(alignment: .topTrailing) {
            RoomScene(room: room, evening: game.isEvening, shelf: game.shelfKinds,
                      coat: game.player?.coat ?? .calico,
                      pose: room == mochiRoom ? game.mochiPose : .sitting,
                      outfits: game.player?.outfitsWorn ?? [],
                      furniture: room == .livingRoom ? game.placedFurniture : [],
                      wall: game.player?.wall ?? .cream,
                      corkboardNotes: friends.corkboard.count,
                      onCorkboard: { showingGuestBook = true },
                      guests: room == .livingRoom ? friends.visitors.map(\.coat) + (game.eventVisitorCoat.map { [$0] } ?? []) : [],
                      decor: room == .livingRoom ? (EventCalendar.active(on: game.eventDay, in: events.events).first?.decor ?? []) : [],
                      showsCat: room == mochiRoom,
                      reaction: room == mochiRoom ? game.reaction : nil,
                      accessibilityText: sceneDescription(current: room, mochiRoom: mochiRoom),
                      cornerRadius: joined ? 0 : 18)
                .accessibilityIdentifier("roomScene")
                .onTapGesture { if room == mochiRoom { openActions() } }
                .gesture(DragGesture(minimumDistance: 30).onEnded { value in
                    if !actionsOpen { swipe(value.translation.width, from: room) }
                })
                .accessibilityAddTraits(room == mochiRoom ? .isButton : [])
                .accessibilityHint(room == mochiRoom ? Text("Opens things to do with \(game.catName)") : Text(""))
            if !joined { roomButtons(room) }
        }
    }

    /// Decorate, cook and Cosy mode: on the room on the phone, in the header on the open Duo (board Duo1).
    @ViewBuilder private func roomButtons(_ room: RoomKind) -> some View {
        ZStack(alignment: .topTrailing) {
            Button { showingCosy = true } label: {
                Image(systemName: "arrow.up.left.and.arrow.down.right")
                    .font(.system(size: 16, weight: .semibold)).foregroundStyle(Theme.ink)
                    .frame(width: Theme.touch, height: Theme.touch)
                    .background(Color.white.opacity(0.88), in: Circle())
            }
            .padding(10)
            .accessibilityLabel(Text("Cosy mode, full screen"))
            if room == .livingRoom {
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
            if room == .kitchen {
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
    }

    /// The walk and today's state, or the action bar while Mochi's is open.
    @ViewBuilder private var dayCards: some View {
        if let error = game.loadError {
            ErrorCard(message: error) { Task { await game.refresh() } }
        }
        if actionsOpen && !fold.isOpen {
            actionBar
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
            ForEach(EventCalendar.active(on: game.eventDay, in: events.events)) { EventCard(event: $0) }
        }
    }

    private var actionBar: some View {
        ActionBar(message: $bubble, onPlay: { showingPlay = true }, onDressUp: { showingDressUp = true },
                  onPhoto: { showingPhoto = true }, onClose: { withAnimation { actionsOpen = false } })
            .transition(.move(edge: .bottom).combined(with: .opacity))
    }

    /// Visitors, welcome home and the tip line.
    @ViewBuilder private func friendCards(current: RoomKind, mochiRoom: RoomKind) -> some View {
        if !actionsOpen || fold.isOpen {
            if let home = friends.welcomeHome {
                WelcomeHomeCard(friend: home.friend, souvenir: home.souvenir)
            }
            ForEach(friends.visitors) { VisitorCard(visitor: $0) }
            if game.isDayOne {
                ColinWelcome()
            } else if current == mochiRoom || fold.isOpen {
                Label("Tap \(game.catName) to pet or play", systemImage: "hand.tap")
                    .font(.footnote).foregroundStyle(Theme.ink2).frame(maxWidth: .infinity)
            }
        }
    }

    // MARK: - Open Duo

    /// Rooms in neighbouring pairs: living room and kitchen, bedroom and bathroom, then the attic.
    private var pairs: [[RoomKind]] {
        stride(from: 0, to: game.rooms.count, by: 2).map { Array(game.rooms[$0..<min($0 + 2, game.rooms.count)]) }
    }

    private func pair(for room: RoomKind) -> [RoomKind] {
        pairs.first { $0.contains(room) } ?? [room]
    }

    private func pairTitle(_ room: RoomKind) -> String {
        // Sentence case: "Living room and kitchen".
        let names = pair(for: room).enumerated().map { $0.offset == 0 ? $0.element.displayName : $0.element.displayName.lowercased() }
        return ListFormatter.localizedString(byJoining: names)
    }

    /// The open Duo, as on the board (Duo1 and DuoM): the header across the top with the room buttons beside the bell,
    /// two neighbouring rooms joined edge to edge across the whole width, then the cards in either half.
    /// The scene may cross the fold; every button and card stays in a half.
    @ViewBuilder private func openDuo(current: RoomKind, mochiRoom: RoomKind) -> some View {
        let rooms = pair(for: current)
        let mochiShown = rooms.contains(mochiRoom)
        VStack(alignment: .leading, spacing: 14) {
            ScreenHeader(subtitle: stepsLine, title: pairTitle(current),
                         onBell: { showingActivity = true }, onMe: { showingMe = true },
                         extras: AnyView(duoHeaderButtons(rooms))) {
                Image(systemName: "pawprint.fill").imageScale(.small).accessibilityHidden(true)
            }
            .padding(.horizontal, 16)
            GeometryReader { geo in
                // The rooms meet at a wall with a doorway that sits on the fold, so nothing you can tap is on it.
                let wall = fold.foldWidth
                let width = (geo.size.width - wall) / 2
                HStack(alignment: .bottom, spacing: 0) {
                    roomView(rooms[0], mochiRoom: mochiRoom, joined: true)
                        .frame(width: width, height: width * 0.75)
                    DoorwayWall(height: width * 0.75)
                        .frame(width: wall, height: width * 0.75)
                    if rooms.count > 1 {
                        roomView(rooms[1], mochiRoom: mochiRoom, joined: true)
                            .frame(width: width, height: width * 0.75)
                    } else {
                        // Only the bottom of the scene shows, so the card fits that part rather than the whole room.
                        NextRoomCard { showingHouse = true }
                            .padding(16)
                            .frame(width: width, height: min(width * 0.75, Self.duoSceneHeight))
                    }
                }
                // The board shows the middle of each room: floor to the top of the window.
                .frame(height: geo.size.height, alignment: .bottom)
                .clipped()
            }
            .frame(height: Self.duoSceneHeight)
            FoldSplit {
                VStack(alignment: .leading, spacing: 14) {
                    RoomBar(rooms: pairs.map { $0[0] }, current: Binding(get: { rooms[0] }, set: { viewing = $0 }),
                            mochiRoom: mochiRoom, catName: game.catName) { showingHouse = true }
                    if actionsOpen && mochiShown {
                        ActionBar(message: $bubble, onPlay: { showingPlay = true }, onDressUp: { showingDressUp = true },
                                  onPhoto: { showingPhoto = true }, onClose: { withAnimation { actionsOpen = false } }, part: .buttons)
                    } else {
                        dayCards
                    }
                }
            } trailing: {
                VStack(alignment: .leading, spacing: 14) {
                    if actionsOpen && mochiShown {
                        ActionBar(message: $bubble, onPlay: {}, onDressUp: {}, onPhoto: {}, onClose: {}, part: .talk)
                    } else {
                        friendCards(current: current, mochiRoom: mochiRoom)
                    }
                }
            }
            .padding(.horizontal, 16)
        }
        .padding(.top, 16)
    }

    /// The wall between two rooms on the open Duo, with an open doorway Mochi walks through.
    private struct DoorwayWall: View {
        var height: CGFloat
        var body: some View {
            ZStack(alignment: .bottom) {
                Color(hex: 0x8A5A3A)
                Color(hex: 0xC99A6B).frame(width: 30, height: height * 0.52)   // the doorway
                Color(hex: 0xB07A4F).frame(height: height * 0.12)              // the floor through it
            }
            .accessibilityHidden(true)
        }
    }

    /// About the height the board gives the rooms on the open Duo's 626-point-tall screen.
    static let duoSceneHeight: CGFloat = 250

    /// Decorate (and Cook when the kitchen is showing) and Cosy mode, in the header on the open Duo.
    private func duoHeaderButtons(_ rooms: [RoomKind]) -> some View {
        HStack(spacing: 8) {
            if rooms.contains(.livingRoom) {
                headerButton("sofa", String(localized: "Decorate")) { showingDecorate = true }
            }
            if rooms.contains(.kitchen) {
                headerButton("frying.pan", String(localized: "Cook treats")) { showingKitchen = true }
            }
            headerButton("arrow.up.left.and.arrow.down.right", String(localized: "Cosy mode, full screen")) { showingCosy = true }
        }
    }

    private func headerButton(_ icon: String, _ label: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.system(size: 17, weight: .medium)).foregroundStyle(Theme.ink)
                .frame(width: Theme.touch, height: Theme.touch)
                .background(Theme.card, in: Circle())
        }
        .accessibilityLabel(Text(label))
    }

    private func openActions() {
        bubble = greeting
        withAnimation(.spring(duration: 0.3)) { actionsOpen = true }
    }

    private var greeting: String {
        String(localized: "\(game.catName) looks up at you and blinks slowly.")
    }

    private var stepsLine: String {
        game.todayLine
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

/// The walk bar with a mark at each find, as on the board (02): "2k fish", "5k yarn", "7k surprise".
struct MilestoneBar: View {
    let progress: Double
    let goal: Int
    let thresholds: [FindThreshold]

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let w = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Theme.softFill)
                    Capsule().fill(Theme.walk).frame(width: max(8, w * min(1, max(0, progress))))
                    ForEach(thresholds.dropLast(), id: \.steps) { t in
                        Rectangle().fill(Theme.ink2.opacity(0.45))
                            .frame(width: 1.5, height: 14)
                            .offset(x: w * fraction(t) - 0.75)
                    }
                }
            }
            .frame(height: 10)
            GeometryReader { geo in
                ForEach(Array(thresholds.enumerated()), id: \.element.steps) { i, t in
                    let last = i == thresholds.count - 1
                    Text(label(t))
                        .font(.caption).foregroundStyle(Theme.ink2)
                        .fixedSize()
                        .frame(width: geo.size.width, alignment: last ? .trailing : .leading)
                        .offset(x: last ? 0 : max(0, geo.size.width * fraction(t) - 22))
                }
            }
            .frame(height: 16)
        }
    }

    private func fraction(_ t: FindThreshold) -> CGFloat {
        goal > 0 ? CGFloat(min(1, Double(t.steps) / Double(goal))) : 0
    }

    private func label(_ t: FindThreshold) -> String {
        let steps = t.steps.formatted(.number.notation(.compactName)).lowercased()
        let what = t.reward?.localizedName.lowercased() ?? String(localized: "surprise")
        return "\(steps) \(what)"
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
            if game.goal.measure == .steps {
                MilestoneBar(progress: game.goalProgress, goal: game.goal.target, thresholds: game.findSchedule.thresholds)
                    .accessibilityHidden(true)
            } else {
                ProgressView(value: game.goalProgress)
                    .tint(Theme.walk)
                    .accessibilityHidden(true)
            }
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
    /// "a fish", "a paper lantern"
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
            PixelSprite(grid: SpriteGrids.colinHead, coat: .ginger, scale: 4, eyes: Colin.eyes)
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

/// On the open Duo, when the last room has no neighbour yet: a nudge to build one.
struct NextRoomCard: View {
    var onHouse: () -> Void
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Room for one more").font(.headline).foregroundStyle(Theme.ink)
            Text("Build the next room with spare finds and it will sit here.").font(.subheadline).foregroundStyle(Theme.ink2)
            Button("Open the house", action: onHouse).buttonStyle(SecondaryButtonStyle())
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .card()
    }
}
