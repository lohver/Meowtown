import Foundation
import os

/// App-wide loggers. Use these instead of `print`.
enum Log {
    private static let subsystem = Bundle.main.bundleIdentifier ?? "com.lohver.meowtown"
    static let app = Logger(subsystem: subsystem, category: "app")
    static let health = Logger(subsystem: subsystem, category: "health")
    static let data = Logger(subsystem: subsystem, category: "data")
    static let game = Logger(subsystem: subsystem, category: "game")
    static let events = Logger(subsystem: subsystem, category: "events")
}

extension Calendar {
    /// The start of the day containing `date`, in the user's calendar.
    func dayStart(_ date: Date) -> Date { startOfDay(for: date) }
}
