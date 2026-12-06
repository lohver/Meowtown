import SwiftUI
import UIKit
import MeowtownCore

/// Full-screen ambient view of your cat's room. The room fills the whole screen (its wall and floor carry on past
/// the picture), the time and steps sit inside it, and the screen stays on only while charging. Dimming is only
/// there to save power and protect the screen (Alvin): while it's kept awake on the charger and nobody has touched
/// it for a few minutes, it rests in a dark low-light look; any touch brings it back. Off the charger iOS turns
/// the screen off as usual, so there's nothing to dim. The picture also shifts a little every few minutes.
/// Seated on a desk (Duo), the room sits on the top half with the time, steps and a pet button below the crease.
struct CosyModeView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.fold) private var fold
    @Dismiss private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingControls = false
    @State private var shift = CGSize.zero
    /// The screen is being kept awake (on the charger).
    @State private var keptAwake = false
    @State private var lastTouch = Date()
    @State private var hideControls: Task<Void, Never>?
    /// How long untouched before resting.
    static let restAfter: TimeInterval = 5 * 60

    private let shiftTimer = Timer.publish(every: 180, on: .main, in: .common).autoconnect()

    var body: some View {
        // Re-read the time every minute so evening light, resting and the clock keep up.
        TimelineView(.everyMinute) { context in
            let night = Self.isNight(context.date)
            let resting = keptAwake && context.date.timeIntervalSince(lastTouch) >= Self.restAfter
            GeometryReader { geo in
                let size = CGSize(width: geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing,
                                  height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom)
                ZStack(alignment: .topLeading) {
                    if let crease = fold.crease {
                        seated(crease: crease.offsetBy(dx: 0, dy: geo.safeAreaInsets.top), size: size, night: night, date: context.date, resting: resting)
                    } else {
                        room(size: size, night: night, resting: resting)
                        clock(date: context.date)
                            .padding(.trailing, max(24, geo.safeAreaInsets.trailing + 16))
                            .padding(.bottom, max(24, geo.safeAreaInsets.bottom + 12))
                            .frame(width: size.width, height: size.height, alignment: .bottomTrailing)
                            .offset(shift)
                    }
                    // Resting: most of the screen goes dark to save power and spare the screen, the room still faintly there.
                    if resting {
                        Color.black.opacity(0.75).allowsHitTesting(false)
                            .frame(width: size.width, height: size.height)
                            .transition(.opacity)
                    }
                    if showingControls {
                        controls
                            .padding(.top, geo.safeAreaInsets.top)
                            .padding(.horizontal, max(16, geo.safeAreaInsets.leading))
                            .frame(width: size.width, height: size.height, alignment: .top)
                    }
                }
                .frame(width: size.width, height: size.height)
                .offset(x: -geo.safeAreaInsets.leading, y: -geo.safeAreaInsets.top)
                .contentShape(Rectangle())
                .onTapGesture {
                    // A tap while resting only wakes the screen.
                    if resting { touched(); return }
                    touched()
                    withAnimation { showingControls.toggle() }
                    if showingControls { hideSoon() }
                }
                .pettable()
                // Petting counts as a touch too. (A drag recogniser here stole the hold from petting.)
                .onChange(of: game.reaction) { touched() }
            }
        }
        .background(Color.black.ignoresSafeArea())
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onReceive(shiftTimer) { _ in
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2)) {
                shift = CGSize(width: CGFloat.random(in: -6...6), height: CGFloat.random(in: -6...6))
            }
        }
        .onAppear { updateIdleTimer() }
        .onReceive(NotificationCenter.default.publisher(for: UIDevice.batteryStateDidChangeNotification)) { _ in updateIdleTimer() }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            UIDevice.current.isBatteryMonitoringEnabled = false
        }
    }

    /// The room filling the space: wider screens crop a sliver off the top and bottom, taller ones carry the wall
    /// on above and the floor on below, so there are never black bars.
    private func room(size: CGSize, night: Bool, resting: Bool = false) -> some View {
        let scene = scene(night: night, resting: resting)
        // A little wider than the screen, so the slow shift that protects the screen never uncovers an edge
        // (Alvin: a strip showed down the right side).
        let width = size.width + 16
        let height = width * 0.75
        let colours = SceneCache.edgeColours(scene.rects)
        return ZStack {
            VStack(spacing: 0) {
                Color(hex: colours.top)
                Color(hex: colours.bottom)
            }
            // The wall and floor past the picture get the same bedtime light as the room.
            .overlay { if game.isNight { Color(hex: 0x23305E).blendMode(.multiply).opacity(0.7) } }
            scene
                .frame(width: width, height: height)
                .offset(shift)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }

    private func scene(night: Bool, resting: Bool) -> RoomScene {
        RoomScene(room: game.mochiRoom, evening: night || game.isEvening, shelf: game.shelfKinds,
                  coat: game.player?.coat ?? .calico, pose: game.mochiPose,
                  outfits: game.player?.outfitsWorn ?? [],
                  furniture: game.mochiRoom == .livingRoom ? game.placedFurniture : [],
                  wall: game.player?.wall ?? .cream,
                  reaction: game.reaction,
                  accessibilityText: Text("\(game.catName) in the \(game.mochiRoom.displayName.lowercased())"),
                  cornerRadius: 0,
                  thoughts: game.thoughts,
                  roomChangeHours: game.roomChangeHours,
                  night: game.isNight,
                  ambient: !resting)
    }

    /// Seated on a desk: the room on the top half, the time, steps and a pet button on the bottom half.
    private func seated(crease: CGRect, size: CGSize, night: Bool, date: Date, resting: Bool) -> some View {
        VStack(spacing: 0) {
            room(size: CGSize(width: size.width, height: crease.minY), night: night, resting: resting)
            Color.black.frame(height: crease.height)
            HStack(alignment: .center, spacing: 16) {
                clock(date: date)
                Spacer()
                Button {
                    game.cuddle()
                    if game.player?.purrHaptics ?? true { Haptics.purr(); CatSounds.purr() }
                } label: {
                    Label("Pet \(game.catName)", systemImage: "hand.raised")
                        .padding(.horizontal, 18).frame(minHeight: Theme.touch)
                        .background(Color.white.opacity(0.14), in: Capsule())
                }
                .foregroundStyle(.white)
            }
            .padding(24)
            .frame(width: size.width, height: max(0, size.height - crease.maxY))
            .background(Color(hex: 0x1C1714))
        }
    }

    private func clock(date: Date) -> some View {
        VStack(alignment: .trailing, spacing: 2) {
            Text(date, style: .time).font(.title3.weight(.semibold).monospacedDigit())
            Text("\(game.today.total.formatted()) steps").font(.footnote)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 14).padding(.vertical, 10)
        .background(Color.black.opacity(0.28), in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .combine)
    }

    /// Just a way out, and it tucks itself away again after a few seconds (Alvin: no instructions on screen).
    private var controls: some View {
        HStack {
            Button("Done") { dismiss() }
                .buttonStyle(.borderedProminent).tint(Theme.ink)
            Spacer()
        }
        .padding(.vertical, 16)
        .transition(.opacity)
    }

    private func touched() {
        if Date().timeIntervalSince(lastTouch) > 1 { withAnimation(.easeOut(duration: 0.4)) { lastTouch = Date() } }
    }

    private func hideSoon() {
        hideControls?.cancel()
        hideControls = Task { @MainActor in
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled else { return }
            withAnimation { showingControls = false }
        }
    }

    /// From 7pm to 6am, the hours the room shows its evening light.
    static func isNight(_ date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= 19 || hour < 6
    }

    /// Keep the screen awake only while the phone is charging, so Cosy mode never drains the battery.
    private func updateIdleTimer() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let state = UIDevice.current.batteryState
        keptAwake = (state == .charging || state == .full)
        UIApplication.shared.isIdleTimerDisabled = keptAwake
        lastTouch = Date()
    }
}
