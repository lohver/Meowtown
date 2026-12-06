import SwiftUI
import UIKit
import MeowtownCore

/// Full-screen ambient view of your cat's room. The room fills the whole screen (its wall and floor carry on past
/// the picture), the time and steps sit inside it, the screen stays on only while charging, the picture shifts a
/// little every few minutes to protect the screen, and it dims from 7pm to 6am.
/// Seated on a desk (Duo), the room sits on the top half with the time, steps and a pet button below the crease.
struct CosyModeView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.fold) private var fold
    @Dismiss private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingControls = false
    @State private var shift = CGSize.zero
    @AppStorage("cosyNightDimming") private var nightDimming = true

    private let shiftTimer = Timer.publish(every: 180, on: .main, in: .common).autoconnect()

    var body: some View {
        // Re-read the time every minute so evening light, dimming and the clock keep up.
        TimelineView(.everyMinute) { context in
            let night = Self.isNight(context.date)
            GeometryReader { geo in
                let size = CGSize(width: geo.size.width + geo.safeAreaInsets.leading + geo.safeAreaInsets.trailing,
                                  height: geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom)
                ZStack(alignment: .topLeading) {
                    if let crease = fold.crease {
                        seated(crease: crease.offsetBy(dx: 0, dy: geo.safeAreaInsets.top), size: size, night: night, date: context.date)
                    } else {
                        room(size: size, night: night)
                        clock(date: context.date)
                            .padding(.trailing, max(24, geo.safeAreaInsets.trailing + 16))
                            .padding(.bottom, max(24, geo.safeAreaInsets.bottom + 12))
                            .frame(width: size.width, height: size.height, alignment: .bottomTrailing)
                            .offset(shift)
                    }
                    if nightDimming && night {
                        Color(hex: 0x0A0F28).opacity(0.5).allowsHitTesting(false)
                            .frame(width: size.width, height: size.height)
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
                .onTapGesture { withAnimation { showingControls.toggle() } }
                .onLongPressGesture(minimumDuration: 0.35) {
                    game.cuddle()
                    if game.player?.purrHaptics ?? true { Haptics.purr() }
                }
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
    private func room(size: CGSize, night: Bool) -> some View {
        let scene = scene(night: night)
        let width = size.width
        let height = width * 0.75
        let colours = SceneCache.edgeColours(scene.rects)
        return ZStack {
            VStack(spacing: 0) {
                Color(hex: colours.top)
                Color(hex: colours.bottom)
            }
            scene
                .frame(width: width, height: height)
                .offset(shift)
        }
        .frame(width: size.width, height: size.height)
        .clipped()
    }

    private func scene(night: Bool) -> RoomScene {
        RoomScene(room: game.mochiRoom, evening: night || game.isEvening, shelf: game.shelfKinds,
                  coat: game.player?.coat ?? .calico, pose: game.mochiPose,
                  outfits: game.player?.outfitsWorn ?? [],
                  furniture: game.mochiRoom == .livingRoom ? game.placedFurniture : [],
                  wall: game.player?.wall ?? .cream,
                  reaction: game.reaction,
                  accessibilityText: Text("\(game.catName) in the \(game.mochiRoom.displayName.lowercased())"),
                  cornerRadius: 0)
    }

    /// Seated on a desk: the room on the top half, the time, steps and a pet button on the bottom half.
    private func seated(crease: CGRect, size: CGSize, night: Bool, date: Date) -> some View {
        VStack(spacing: 0) {
            room(size: CGSize(width: size.width, height: crease.minY), night: night)
            Color.black.frame(height: crease.height)
            HStack(alignment: .center, spacing: 16) {
                clock(date: date)
                Spacer()
                Button {
                    game.cuddle()
                    if game.player?.purrHaptics ?? true { Haptics.purr() }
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

    private var controls: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent).tint(Theme.ink)
                Spacer()
                Toggle(isOn: $nightDimming) { Label("Night dimming", systemImage: "moon") }
                    .toggleStyle(.button).buttonStyle(.bordered).tint(.white)
            }
            Text(nightDimming ? "Dims from 7pm to 6am." : "Night dimming is off.")
                .font(.footnote).foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
            Text("Tap to hide these. Hold to give \(game.catName) a head rub.")
                .font(.footnote).foregroundStyle(.white)
                .padding(.horizontal, 10).padding(.vertical, 6)
                .background(Color.black.opacity(0.4), in: RoundedRectangle(cornerRadius: 10))
        }
        .padding(.vertical, 16)
    }

    /// From 7pm to 6am, the same hours the room turns to evening.
    static func isNight(_ date: Date, calendar: Calendar = .current) -> Bool {
        let hour = calendar.component(.hour, from: date)
        return hour >= 19 || hour < 6
    }

    /// Keep the screen awake only while the phone is charging, so Cosy mode never drains the battery.
    private func updateIdleTimer() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let state = UIDevice.current.batteryState
        UIApplication.shared.isIdleTimerDisabled = (state == .charging || state == .full)
    }
}
