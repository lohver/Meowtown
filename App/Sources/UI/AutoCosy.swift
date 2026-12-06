import SwiftUI
import UIKit
import CoreMotion

/// Stand the Duo up, partly open and still on a table, and Cosy mode comes up by itself (Alvin). Holding it like
/// a book in your hands moves it a little, so that doesn't count. Fold it flat or shut and Cosy mode goes away again,
/// if it came up this way. Needs the iPhone Duo SDK; on other phones and older builds it does nothing.
struct AutoCosy: View {
    @Binding var showingCosy: Bool

    var body: some View {
        RotateToCosy(showingCosy: $showingCosy)
        #if DUO_SDK
        if #available(iOS 27.1, *) {
            HingeWatcher(showingCosy: $showingCosy)
        }
        #endif
    }
}

/// Turn the phone on its side and Cosy mode fills the screen; turn it back upright and it goes again, if it came up
/// this way (Alvin). On the Duo only while it's closed: open, it's already wide and has layouts of its own.
private struct RotateToCosy: View {
    @Binding var showingCosy: Bool
    @Environment(\.fold) private var fold
    @State private var openedByTurning = false
    @State private var check: Task<Void, Never>?

    var body: some View {
        GeometryReader { geo in
            Color.clear
                .onChange(of: geo.size, initial: true) { _, size in decide(size) }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private func decide(_ size: CGSize) {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return }
        check?.cancel()
        // Wait for the turn (or a Duo opening) to settle, then look again at the fold as it is now.
        check = Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            let wide = size.width > size.height
            let phoneLike = fold.division == nil && fold.crease == nil
            if wide && phoneLike && !showingCosy {
                openedByTurning = true
                showingCosy = true
            } else if (!wide || !phoneLike) && openedByTurning {
                openedByTurning = false
                showingCosy = false
            }
        }
    }
}

#if DUO_SDK
@available(iOS 27.1, *)
private struct HingeWatcher: View {
    @Binding var showingCosy: Bool
    @State private var partlyOpen = false
    @State private var openedByStanding = false
    @State private var stillness = Stillness()

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onHingeChange { _, context in
                let partly = context.hinge?.status == .partiallyOpen
                partlyOpen = partly
                if partly {
                    stillness.start { still in
                        if still && partlyOpen && !showingCosy {
                            openedByStanding = true
                            showingCosy = true
                        }
                    }
                } else {
                    stillness.stop()
                    if openedByStanding { showingCosy = false; openedByStanding = false }
                }
            }
            .onDisappear { stillness.stop() }
    }
}
#endif

/// Tells when the phone has been resting still for a few seconds, from the accelerometer.
/// Motion readings stay on the phone and need no permission.
@MainActor
final class Stillness {
    private let motion = CMMotionManager()
    private var samples: [Double] = []
    private var stillSince: Date?

    func start(_ report: @escaping @MainActor (Bool) -> Void) {
        guard motion.isAccelerometerAvailable, !motion.isAccelerometerActive else { return }
        samples = []
        stillSince = nil
        motion.accelerometerUpdateInterval = 0.1
        motion.startAccelerometerUpdates(to: .main) { [weak self] data, _ in
            guard let self, let a = data?.acceleration else { return }
            MainActor.assumeIsolated {
                self.samples.append((a.x * a.x + a.y * a.y + a.z * a.z).squareRoot())
                if self.samples.count > 20 { self.samples.removeFirst() }
                guard self.samples.count == 20 else { return }
                let mean = self.samples.reduce(0, +) / 20
                let variance = self.samples.reduce(0) { $0 + ($1 - mean) * ($1 - mean) } / 20
                if variance < 0.00005 {
                    if self.stillSince == nil { self.stillSince = Date() }
                    if let since = self.stillSince, Date().timeIntervalSince(since) > 3 { report(true) }
                } else {
                    self.stillSince = nil
                }
            }
        }
    }

    func stop() {
        motion.stopAccelerometerUpdates()
        samples = []
        stillSince = nil
    }
}
