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

/// Turn the phone on its side and Cosy mode fills the screen, in landscape; turn it back upright and it goes again,
/// if it came up this way (Alvin). Everything else stays upright on a phone: the app itself never turns to landscape
/// behind Cosy mode. On the Duo this is only while it's closed; open, it's already wide and turns as it likes.
private struct RotateToCosy: View {
    @Binding var showingCosy: Bool
    @Environment(\.fold) private var fold
    @State private var openedByTurning = false

    private var phoneLike: Bool {
        UIDevice.current.userInterfaceIdiom == .phone && !fold.hasFold && fold.division == nil && fold.crease == nil
    }

    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .accessibilityHidden(true)
            .onAppear {
                UIDevice.current.beginGeneratingDeviceOrientationNotifications()
                lock(showingCosy ? .allButUpsideDown : .portrait)
            }
            .onChange(of: fold) { lock(showingCosy ? .allButUpsideDown : .portrait) }
            .onChange(of: showingCosy) { _, showing in
                if !showing {
                    openedByTurning = false
                    lock(.portrait, turnTo: .portrait)
                }
            }
            .onReceive(NotificationCenter.default.publisher(for: UIDevice.orientationDidChangeNotification)) { _ in
                turned(UIDevice.current.orientation)
            }
    }

    private func turned(_ orientation: UIDeviceOrientation) {
        guard phoneLike else { return }
        if orientation.isLandscape {
            // The device's landscape left is the interface's landscape right, and the other way round.
            let side: UIInterfaceOrientationMask = orientation == .landscapeLeft ? .landscapeRight : .landscapeLeft
            // Cosy mode appears at once, without sliding up, and turns with the screen in one smooth movement
            // (Alvin: sliding up while turning looked rough).
            lock(.allButUpsideDown, turnTo: side)
            if !showingCosy {
                openedByTurning = true
                var still = Transaction()
                still.disablesAnimations = true
                withTransaction(still) { showingCosy = true }
            }
        } else if orientation == .portrait {
            if openedByTurning {
                openedByTurning = false
                var still = Transaction()
                still.disablesAnimations = true
                withTransaction(still) { showingCosy = false }
            }
            lock(.portrait, turnTo: .portrait)
        }
    }

    /// Sets which ways the app may turn, and turns it now if asked.
    private func lock(_ mask: UIInterfaceOrientationMask, turnTo: UIInterfaceOrientationMask? = nil) {
        AppDelegate.orientations = phoneLike ? mask : .all
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows { window.rootViewController?.setNeedsUpdateOfSupportedInterfaceOrientations() }
            if let turnTo, phoneLike {
                scene.requestGeometryUpdate(.iOS(interfaceOrientations: turnTo)) { error in
                    Log.app.notice("Couldn't turn the screen: \(error.localizedDescription, privacy: .public)")
                }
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
