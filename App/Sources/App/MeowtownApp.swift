import SwiftUI
import UIKit
import SwiftData
import MeowtownCore

@main
struct MeowtownApp: App {
    @UIApplicationDelegateAdaptor(AppDelegate.self) private var appDelegate
    @State private var launch = AppLaunch.make()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            Group {
                switch launch {
                case .ready(let container, let game, let friends, let events):
                    FoldReader {
                        AppRoot(game: game)
                            .environment(friends)
                            .environment(events)
                            .modelContainer(container)
                    }
                case .failed(let message):
                    StartupErrorView(message: message) { launch = AppLaunch.make() }
                }
            }
            .preferredColorScheme(.light)
        }
        .onChange(of: scenePhase) { _, phase in
            if case .ready(_, let game, let friends, let events) = launch {
                game.isInForeground = phase == .active
                if phase == .active {
                    Task {
                        await game.refresh()
                        await friends.refresh()
                        // New events can arrive without an app update; today's walk counts if one just started.
                        await events.refresh()
                        game.recordEventGoalDayIfReached()
                    }
                }
            }
        }
    }
}

/// Builds the saved-data container and the game store. Fails gently if the store can't open.
extension DemoOptions {
    /// Today's pretend steps for each demo state.
    static func demoToday(_ args: [String]) -> DaySteps {
        if args.contains("-noSteps") { return DaySteps(walking: 0, running: 0, metres: 0) }
        if args.contains("-dayOne") { return DaySteps(walking: 820, running: 0, metres: 590) }
        if args.contains("-restDay") { return DaySteps(walking: 2_140, running: 0, metres: 1540) }
        if args.contains("-goalReached") { return DaySteps(walking: 7_240, running: 0, metres: 5212) }
        if args.contains("-zoomies") { return DaySteps(walking: 880, running: 2_140, metres: 2174) }
        return DaySteps(walking: 5_180, running: 0, metres: 3729)
    }
}

enum AppLaunch {
    case ready(ModelContainer, GameStore, FriendsStore, EventStore)
    case failed(String)

    @MainActor
    static func make() -> AppLaunch {
        let args = ProcessInfo.processInfo.arguments
        let useDemo = args.contains("-demoSteps") || isSimulator
        do {
            let container = try Persistence.makeContainer(inMemory: args.contains("-inMemory"))
            let source: StepSource
            if useDemo {
                let demo = DemoStepSource(today: DemoOptions.demoToday(args))
                if let i = args.firstIndex(of: "-morningSteps"), args.indices.contains(i + 1), let n = Int(args[i + 1]) {
                    demo.morningSteps = n
                }
                source = demo
            } else {
                source = HealthKitStepSource()
            }
            let game = GameStore(steps: source, context: container.mainContext, now: DemoOptions.clock(),
                                 notifier: LocalNotifier())
            // HealthKit can wake the app in the background; finds then arrive as notifications.
            game.isInForeground = UIApplication.shared.applicationState != .background
            if args.contains("-demoPlayer") { game.seedDemoPlayerIfNeeded() }
            if args.contains("-dayOne") { game.seedDayOneIfNeeded() }
            #if DEBUG
            if args.contains("-zoomies") { game.pretendRunningNow() }
            if args.contains("-allExplored") { game.player?.exploreSteps = 60 * TownMap.stepsPerArea }
            if args.contains("-newLand") { game.pendingLand = TownMap.landmarks.filter { $0.id == "grove" } }
            if let i = args.firstIndex(of: "-eventGoalDays"), args.indices.contains(i + 1), let n = Int(args[i + 1]) {
                game.pretendEventGoalDays(n)
            }
            // In demos and UI tests, cats never turn up by chance (a surprise sheet would get in the way);
            // -luckyEncounters makes a cat whose condition is met turn up at once.
            if useDemo { game.encounterRoll = args.contains("-luckyEncounters") ? { 0 } : { 0.999 } }
            #endif
            // Pretend friends only for an established demo player; a brand-new player has none yet.
            let friendsService: FriendsService = useDemo
                ? (args.contains("-demoPlayer") ? DemoFriendsService(now: Date()) as FriendsService : EmptyFriendsService())
                : (hasICloud ? CloudKitFriendsService() as FriendsService : UnavailableFriendsService())
            let friends = FriendsStore(service: friendsService, context: container.mainContext, game: game)
            // Seasonal events: the built-in ones plus any published in CloudKit's public database.
            let events = useDemo
                ? EventStore(service: BuiltInOnlyEventService(), cacheURL: nil)
                : EventStore(service: CloudKitEventService())
            game.eventsProvider = { [weak events] in events?.events ?? BuiltInEvents.all }
            game.upgradeSavedData()
            // Listen for new steps from launch, not from when a screen appears: when HealthKit wakes the app in the
            // background no screen appears, so the widgets and Lock Screen never heard about the walk (Alvin: the
            // widget only updated after opening the app).
            game.startObserving()
            return .ready(container, game, friends, events)
        } catch {
            Log.data.fault("Store failed to open: \(error.localizedDescription, privacy: .public)")
            return .failed(String(localized: "Meowtown couldn't open its saved data. Please restart the app. If this keeps happening, contact us from the App Store page."))
        }
    }

    /// CloudKit is only touched when the app is signed with the iCloud container, so unsigned test builds never crash.
    private static var hasICloud: Bool {
        guard !isSimulator else { return false }
        return FileManager.default.ubiquityIdentityToken != nil
    }

    private static var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }
}

/// Launch options for previews, screenshots and testing on the simulator. Ignored in normal use.
enum DemoOptions {
    /// `-demoHour 20` pins the clock to that hour today, so screenshots show a chosen time of day.
    static func value(after flag: String) -> String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: flag), args.indices.contains(i + 1) else { return nil }
        return args[i + 1]
    }

    static func clock() -> () -> Date {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-demoHour"), args.indices.contains(i + 1), let hour = Int(args[i + 1]) else {
            return Date.init
        }
        return { Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date() }
    }

    /// `-duoOpen` frames the app at the open iPhone Duo's size with a fold down the middle (debug builds only).
    static var simulatesDuo: Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains("-duoOpen")
        #else
        false
        #endif
    }

    /// `-screen name` opens a particular screen at launch, for screenshots.
    static var screen: String? {
        let args = ProcessInfo.processInfo.arguments
        guard let i = args.firstIndex(of: "-screen"), args.indices.contains(i + 1) else { return nil }
        return args[i + 1]
    }
}

struct AppRoot: View {
    let game: GameStore
    @Environment(FriendsStore.self) private var friends
    @State private var panels = PanelHost()

    var body: some View {
        Group {
            if game.player?.hasFinishedOnboarding == true {
                if DemoOptions.screen == "widgets" {
                    WidgetGalleryView()
                } else if DemoOptions.screen == "notificationSettings" {
                    NavigationStack { NotificationSettingsView() }
                } else if DemoOptions.screen == "wakeAlarm" {
                    NavigationStack { WakeAlarmView() }
                } else {
                    RootView()
                }
            } else {
                OnboardingView()
            }
        }
        .overlay(alignment: .topTrailing) { PanelOverlay() }
        .environment(panels)
        .environment(game)
        .task {
            game.startObserving()
            // A silent push from CloudKit (a visit, a gift, a note) refreshes friends in the background.
            AppDelegate.refreshFriends = { [weak friends] in
                guard let friends else { return false }
                await friends.refresh()
                return friends.errorMessage == nil
            }
            await game.refresh()
            await friends.refresh()
            #if DEBUG
            if ProcessInfo.processInfo.arguments.contains("-wandered") { friends.pretendWanderedHome() }
            #endif
        }
        .onReceive(NotificationCenter.default.publisher(for: .friendAccepted)) { _ in
            Task { await friends.refresh() }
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
