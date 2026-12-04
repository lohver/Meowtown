import Foundation
import UserNotifications
import MeowtownCore

/// Sends local notifications. A protocol so tests can count what would be sent.
@MainActor
protocol NoticePosting: AnyObject {
    func requestAuthorization() async -> Bool
    func post(id: String, title: String, body: String) async
}

/// The real notifier, backed by the system notification centre. Everything is local: nothing goes to a server.
@MainActor
final class LocalNotifier: NoticePosting {
    private let center = UNUserNotificationCenter.current()

    func requestAuthorization() async -> Bool {
        do {
            return try await center.requestAuthorization(options: [.alert, .sound, .badge])
        } catch {
            Log.app.error("Notification permission failed: \(error.localizedDescription, privacy: .public)")
            return false
        }
    }

    func post(id: String, title: String, body: String) async {
        let settings = await center.notificationSettings()
        guard settings.authorizationStatus == .authorized || settings.authorizationStatus == .provisional else { return }
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.threadIdentifier = "meowtown"
        let request = UNNotificationRequest(identifier: id, content: content, trigger: nil)
        do {
            try await center.add(request)
        } catch {
            Log.app.error("Notification not sent: \(error.localizedDescription, privacy: .public)")
        }
    }
}

/// Used in previews, screenshots and tests. Remembers what it would have sent.
@MainActor
final class RecordingNotifier: NoticePosting {
    private(set) var sent: [(title: String, body: String)] = []
    var allow = true

    func requestAuthorization() async -> Bool { allow }

    func post(id: String, title: String, body: String) async {
        sent.append((title, body))
    }
}
