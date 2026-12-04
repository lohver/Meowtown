import Foundation

/// The kinds of notification Meowtown sends. Visits arrive with friends (Stage 3).
public enum NoticeKind: String, CaseIterable, Sendable {
    case find, visit, eveningNudge
}

/// How many notifications are left today. At most `cap` a day (1, 3 or 5), one evening nudge at most,
/// and nothing overnight.
public struct NoticeBudget: Equatable, Sendable {
    public static let allowedCaps = [1, 3, 5]
    public static let quietStart = 22
    public static let quietEnd = 7

    public var cap: Int
    public var sent: Int
    public var nudgeSent: Bool

    public init(cap: Int, sent: Int = 0, nudgeSent: Bool = false) {
        self.cap = NoticeBudget.allowedCaps.contains(cap) ? cap : 3
        self.sent = sent
        self.nudgeSent = nudgeSent
    }

    public static func isQuiet(hour: Int) -> Bool { hour >= quietStart || hour < quietEnd }

    public func allows(_ kind: NoticeKind, hour: Int) -> Bool {
        guard !NoticeBudget.isQuiet(hour: hour), sent < cap else { return false }
        return kind != .eveningNudge || !nudgeSent
    }

    public mutating func record(_ kind: NoticeKind) {
        sent += 1
        if kind == .eveningNudge { nudgeSent = true }
    }
}

/// One gentle nudge in the evening, and only when the goal is within reach.
public enum EveningNudge {
    public static let hours = 18..<21
    /// Close means at least this share of the goal is done.
    public static let closeShare = 0.7

    public static func shouldNudge(steps: Int, goal: Int, hour: Int) -> Bool {
        guard goal > 0, hours.contains(hour), steps < goal else { return false }
        return Double(steps) >= Double(goal) * closeShare
    }
}

/// The local wake-up alarm the player can set. Stop and Snooze only.
public struct WakeAlarm: Equatable, Codable, Sendable {
    public static let snoozeMinutes = 9

    public var isOn: Bool
    public var hour: Int
    public var minute: Int
    /// Calendar weekdays, 1 is Sunday. Empty means every day.
    public var weekdays: Set<Int>

    public init(isOn: Bool = false, hour: Int = 7, minute: Int = 0, weekdays: Set<Int> = [2, 3, 4, 5, 6]) {
        self.isOn = isOn
        self.hour = min(23, max(0, hour))
        self.minute = min(59, max(0, minute))
        self.weekdays = weekdays.filter { (1...7).contains($0) }
    }

    public var everyDay: Bool { weekdays.isEmpty || weekdays.count == 7 }
}
