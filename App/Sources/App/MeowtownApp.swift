import SwiftUI
import SwiftData
import MeowtownCore

@main
struct MeowtownApp: App {
    @State private var launch = AppLaunch.make()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                switch launch {
                case .ready(let container, let game):
                    AppRoot(game: game)
                        .modelContainer(container)
                case .failed(let message):
                    StartupErrorView(message: message) { launch = AppLaunch.make() }
                }
            }
            .preferredColorScheme(.light)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active, case .ready(_, let game) = launch {
                Task { await game.refresh() }
            }
        }
    }
}

/// Builds the saved-data container and the game store. Fails gently if the store can't open.
enum AppLaunch {
    case ready(ModelContainer, GameStore)
    case failed(String)

    @MainActor
    static func make() -> AppLaunch {
        let args = ProcessInfo.processInfo.arguments
        let useDemo = args.contains("-demoSteps") || isSimulator
        do {
            let container = try Persistence.makeContainer(inMemory: args.contains("-inMemory"))
            let source: StepSource = useDemo ? DemoStepSource() : HealthKitStepSource()
            let game = GameStore(steps: source, context: container.mainContext)
            return .ready(container, game)
        } catch {
            Log.data.fault("Store failed to open: \(error.localizedDescription, privacy: .public)")
            return .failed(String(localized: "Meowtown couldn't open its saved data. Please restart the app. If this keeps happening, contact us from the App Store page."))
        }
    }

    private static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
}

struct AppRoot: View {
    let game: GameStore

    var body: some View {
        Group {
            if game.player?.hasFinishedOnboarding == true {
                RootView()
            } else {
                OnboardingView()
            }
        }
        .environment(game)
        .task {
            game.startObserving()
            await game.refresh()
        }
    }
}

struct StartupErrorView: View {
    let message: String
    let retry: () -> Void

    var body: some View {
        VStack(spacing: 20) {
            PixelSprite(grid: SpriteGrids.sleep, coat: .calico, scale: 6)
            Text(message)
                .font(.body)
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)
            Button("Try again", action: retry)
                .buttonStyle(PrimaryButtonStyle())
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Theme.cream)
    }
}
