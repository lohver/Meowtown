import Foundation
import SwiftUI
import AlarmKit
import MeowtownCore

/// The optional wake-up alarm. A real alarm through AlarmKit: it rings on silent, with Stop and Snooze only.
@available(iOS 26.0, *)
@MainActor
enum WakeAlarmScheduler {
    enum Failure: LocalizedError {
        case notAllowed
        var errorDescription: String? {
            String(localized: "Meowtown isn't allowed to set alarms. You can turn this on in Settings, under Meowtown.")
        }
    }

    static func authorize() async -> Bool {
        switch AlarmManager.shared.authorizationState {
        case .authorized: return true
        case .denied: return false
        default:
            do {
                return try await AlarmManager.shared.requestAuthorization() == .authorized
            } catch {
                Log.app.error("Alarm permission failed: \(error.localizedDescription, privacy: .public)")
                return false
            }
        }
    }

    /// Cancels any earlier alarm, then schedules the new one if it's on. Returns the new alarm's ID.
    static func apply(_ alarm: WakeAlarm, catName: String, coatRaw: String, replacing oldID: String?) async throws -> String? {
        if let oldID, let uuid = UUID(uuidString: oldID) { cancel(uuid) }
        guard alarm.isOn else { return nil }
        guard await authorize() else { throw Failure.notAllowed }

        let days: [Locale.Weekday] = (alarm.everyDay ? Array(1...7) : alarm.weekdays.sorted()).compactMap(weekday)
        let schedule = Alarm.Schedule.relative(.init(time: .init(hour: alarm.hour, minute: alarm.minute),
                                                     repeats: .weekly(days)))
        let stop = AlarmButton(text: "Stop", textColor: .white, systemImageName: "stop.circle")
        let snooze = AlarmButton(text: "Snooze", textColor: .white, systemImageName: "moon.zzz")
        let alert = AlarmPresentation.Alert(title: LocalizedStringResource("\(catName) is awake. Time for a walk?"),
                                            stopButton: stop, secondaryButton: snooze, secondaryButtonBehavior: .countdown)
        let attributes = AlarmAttributes<WakeUpMetadata>(presentation: AlarmPresentation(alert: alert),
                                                         metadata: WakeUpMetadata(catName: catName, coatRaw: coatRaw),
                                                         tintColor: Theme.walk)
        let configuration = AlarmManager.AlarmConfiguration<WakeUpMetadata>(
            countdownDuration: Alarm.CountdownDuration(preAlert: nil, postAlert: TimeInterval(WakeAlarm.snoozeMinutes * 60)),
            schedule: schedule,
            attributes: attributes)
        let id = UUID()
        _ = try await AlarmManager.shared.schedule(id: id, configuration: configuration)
        Log.app.info("Wake-up alarm set")
        return id.uuidString
    }

    static func cancel(_ id: UUID) {
        do { try AlarmManager.shared.cancel(id: id) } catch {
            Log.app.notice("Alarm already gone: \(error.localizedDescription, privacy: .public)")
        }
    }

    private static func weekday(_ number: Int) -> Locale.Weekday? {
        switch number {
        case 1: return .sunday
        case 2: return .monday
        case 3: return .tuesday
        case 4: return .wednesday
        case 5: return .thursday
        case 6: return .friday
        case 7: return .saturday
        default: return nil
        }
    }
}
