import UIKit
import CloudKit

/// Accepting a friend's invite link. iOS hands the invite to the scene delegate; the friend's home then appears
/// in the shared database, and the next friends refresh picks it up.
final class AppDelegate: NSObject, UIApplicationDelegate {
    func application(_ application: UIApplication, configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        configuration.delegateClass = SceneDelegate.self
        return configuration
    }
}

final class SceneDelegate: NSObject, UIWindowSceneDelegate {
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith metadata: CKShare.Metadata) {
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
