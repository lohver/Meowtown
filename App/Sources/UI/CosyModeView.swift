import SwiftUI
import UIKit
import MeowtownCore

/// Full-screen ambient view of Mochi's room. Keeps the screen on only while charging,
/// nudges the picture slightly every few minutes to protect the screen, and dims at night.
struct CosyModeView: View {
    @Environment(GameStore.self) private var game
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var showingControls = false
    @State private var shift = CGSize.zero
    @State private var nightDimming = true

    private let shiftTimer = Timer.publish(every: 180, on: .main, in: .common).autoconnect()

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.ignoresSafeArea()
                RoomScene(room: game.mochiRoom, evening: game.isEvening, shelf: game.shelfKinds,
                          coat: game.player?.coat ?? .calico, pose: game.mochiPose,
                          outfits: game.player?.outfitsWorn ?? [],
                          furniture: game.mochiRoom == .livingRoom ? game.placedFurniture : [],
                          wall: game.player?.wall ?? .cream,
                          accessibilityText: Text("\(game.catName) in the \(game.mochiRoom.displayName.lowercased())"))
                    .frame(width: min(geo.size.width, geo.size.height * 4 / 3))
                    .offset(shift)
                if nightDimming && game.isEvening {
                    Color(hex: 0x0A0F28).opacity(0.45).ignoresSafeArea().allowsHitTesting(false)
                }
                VStack(alignment: .trailing, spacing: 2) {
                    Text(Date.now, style: .time).font(.footnote.weight(.medium))
                    Text("\(game.today.total.formatted()) steps").font(.footnote)
                }
                .foregroundStyle(.white.opacity(0.5))
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
                .padding(20)
                .offset(shift)
                if showingControls { controls }
            }
            .contentShape(Rectangle())
            .onTapGesture { withAnimation { showingControls.toggle() } }
        }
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

    private var controls: some View {
        VStack {
            HStack {
                Button("Done") { dismiss() }
                    .buttonStyle(.borderedProminent).tint(Theme.ink)
                Spacer()
                Toggle(isOn: $nightDimming) { Label("Night dimming", systemImage: "moon") }
                    .toggleStyle(.button).buttonStyle(.bordered).tint(.white)
            }
            Spacer()
            Text("\(game.catName) is in the \(game.mochiRoom.displayName.lowercased()).")
                .font(.footnote).padding(10)
                .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 12))
        }
        .padding(16)
    }

    /// Keep the screen awake only while the phone is charging, so Cosy mode never drains the battery.
    private func updateIdleTimer() {
        UIDevice.current.isBatteryMonitoringEnabled = true
        let state = UIDevice.current.batteryState
        UIApplication.shared.isIdleTimerDisabled = (state == .charging || state == .full)
    }
}
