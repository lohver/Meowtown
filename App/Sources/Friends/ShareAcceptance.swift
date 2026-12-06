import UIKit
import CloudKit
import MeowtownCore

/// Accepting a friend's invite link, and silent pushes from CloudKit when friends change.
/// iOS hands an invite to the scene delegate, at a cold launch too; the friend's home then appears in the
/// shared database, and the next friends refresh picks it up.
final class AppDelegate: NSObject, UIApplicationDelegate {
    /// Set by the app once its stores are ready: refreshes friends and reports whether anything came in.
    @MainActor static var refreshFriends: (() async -> Bool)?

    /// Which ways the app may turn. On a phone (or a closed Duo) the app stays upright and only Cosy mode turns on
    /// its side (Alvin: the app shouldn't go landscape behind it); an open Duo, or an iPad, can turn any way.
    @MainActor static var orientations: UIInterfaceOrientationMask = .all

    func application(_ application: UIApplication, supportedInterfaceOrientationsFor window: UIWindow?) -> UIInterfaceOrientationMask {
        MainActor.assumeIsolated { AppDelegate.orientations }
    }

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil) -> Bool {
        // Silent pushes need no permission prompt; they only wake the app to fetch friends.
        application.registerForRemoteNotifications()
        return true
    }

    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }

    func application(_ application: UIApplication, didFailToRegisterForRemoteNotificationsWithError error: Error) {
        // Friends still refresh each time the app opens; pushes just make it sooner.
        Log.app.error("No push registration: \(error.localizedDescription, privacy: .public)")
    }

    func application(_ application: UIApplication, didReceiveRemoteNotification userInfo: [AnyHashable: Any]) async
        -> UIBackgroundFetchResult {
        guard CKNotification(fromRemoteNotificationDictionary: userInfo) != nil else { return .noData }
        guard let refresh = await AppDelegate.refreshFriends else { return .noData }
        return await refresh() ? .newData : .noData
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    /// An invite tapped while the app wasn't running arrives here instead of the method below.
    func scene(_ scene: UIScene, willConnectTo session: UISceneSession, options connectionOptions: UIScene.ConnectionOptions) {
        if let metadata = connectionOptions.cloudKitShareMetadata { accept(metadata) }
        for activity in connectionOptions.userActivities { openInvite(from: activity) }
    }

    /// A meowtown.app/join link tapped with the app installed (a universal link).
    func scene(_ scene: UIScene, continue userActivity: NSUserActivity) {
        openInvite(from: userActivity)
    }

    private func openInvite(from activity: NSUserActivity) {
        guard activity.activityType == NSUserActivityTypeBrowsingWeb, let link = activity.webpageURL,
              let share = InviteLink.iCloud(from: link) else { return }
        Task { @MainActor in
            do {
                let metadata = try await CKContainer(identifier: CloudKitFriendsService.containerID).shareMetadata(for: share)
                accept(metadata)
            } catch {
                // Let iOS handle the iCloud link the usual way, which also offers to accept it.
                Log.app.error("Invite link not read: \(error.localizedDescription, privacy: .public)")
                _ = await UIApplication.shared.open(share)
            }
        }
    }

    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
        accept(metadata)
    }

    private func accept(_ metadata: CKShare.Metadata) {
        Task { @MainActor in
            do {
                try await CloudKitFriendsService.accept(metadata)
                NotificationCenter.default.post(name: .friendAccepted, object: nil)
            } catch {
                Log.app.error("Invite not accepted: \(error.localizedDescription, privacy: .public)")
                NotificationCenter.default.post(name: .friendAcceptFailed, object: nil)
            }
        }
    }
}

extension Notification.Name {
    static let friendAccepted = Notification.Name("friendAccepted")
    static let friendAcceptFailed = Notification.Name("friendAcceptFailed")
}
