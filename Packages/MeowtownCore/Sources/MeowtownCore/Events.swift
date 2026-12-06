import Foundation

// Seasonal events: limited-time finds, a visiting cat and a keepsake, switched on by date.
// Events are content, not code. They ship in the app (a fallback) and can arrive later as data
// from CloudKit, so a new event needs no app update. Everything in an event is earned by walking:
// nothing here can be bought, and missing an event costs nothing, because its items come back next year.

/// Words in each language, keyed by language code. English ("en") is always there and is the fallback.
public struct LocalizedText: Codable, Hashable, Sendable {
    public var values: [String: String]

    public init(_ english: String, others: [String: String] = [:]) {
        values = others.merging(["en": english]) { _, english in english }
    }

    public init(from decoder: Decoder) throws {
        values = try decoder.singleValueContainer().decode([String: String].self)
    }

    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(values)
    }

    /// The words for the first of `languages` that has them, else English.
    public func resolved(for languages: [String]) -> String {
        for language in languages {
            let code = String(language.prefix(while: { $0 != "-" && $0 != "_" }))
            if let words = values[language] ?? values[code], !words.isEmpty { return words }
        }
        return values["en"] ?? ""
    }

    public var isValid: Bool { !(values["en"] ?? "").trimmingCharacters(in: .whitespaces).isEmpty }
}

extension PixelRect: Codable {
    enum CodingKeys: String, CodingKey { case x, y, w, h, rgb }

    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.init(try c.decode(Int.self, forKey: .x), try c.decode(Int.self, forKey: .y),
                  try c.decode(Int.self, forKey: .w), try c.decode(Int.self, forKey: .h),
                  try c.decode(UInt32.self, forKey: .rgb))
    }

    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(x, forKey: .x); try c.encode(y, forKey: .y)
        try c.encode(w, forKey: .w); try c.encode(h, forKey: .h)
        try c.encode(rgb, forKey: .rgb)
    }
}

/// Something you can find during an event, drawn as a 16 x 16 pixel icon like every other find.
public struct EventItem: Codable, Hashable, Identifiable, Sendable {
    public static let artSize = 16

    public var id: String
    public var name: LocalizedText
    public var art: [PixelRect]

    public init(id: String, name: LocalizedText, art: [PixelRect]) {
        self.id = id; self.name = name; self.art = art
    }

    /// An id, an English name, and art that stays inside the 16 x 16 icon.
    public var isValid: Bool {
        !id.isEmpty && name.isValid && !art.isEmpty && art.allSatisfy { r in
            r.x >= 0 && r.y >= 0 && r.w > 0 && r.h > 0 && r.x + r.w <= Self.artSize && r.y + r.h <= Self.artSize && r.rgb <= 0xFFFFFF
        }
    }
}

/// A cat who drops by during the event, on goal days, and goes home when it ends.
public struct EventVisitor: Codable, Hashable, Sendable {
    public var name: LocalizedText
    public var note: LocalizedText
    /// A coat from the game's coats, so the visitor is drawn with the same sprites as every other cat.
    public var coat: String

    public init(name: LocalizedText, note: LocalizedText, coat: String) {
        self.name = name; self.note = note; self.coat = coat
    }
}

/// One seasonal event. Dates are calendar days in the player's own time zone, written as YYYY-MM-DD.
public struct GameEvent: Codable, Hashable, Identifiable, Sendable {
    /// The newest event format this version of the game can show. Events in a newer format are skipped
    /// until the player updates, so old versions never show half an event.
    public static let supportedFormat = 1

    public var id: String
    /// Bumped when an event's content is corrected, so the newer copy wins.
    public var version: Int
    public var format: Int
    public var name: LocalizedText
    public var blurb: LocalizedText
    public var start: String
    public var end: String
    /// Found one at a time, one per goal day, in this order, until you have them all.
    public var finds: [EventItem]
    public var visitor: EventVisitor?
    /// Kept forever. Earned on the `keepsakeAfter`th goal day of the event.
    public var keepsake: EventItem?
    public var keepsakeAfter: Int
    /// Decorations drawn over the living room while the event is on (320 x 240 scene pixels). Optional.
    public var decor: [PixelRect]?

    public init(id: String, version: Int = 1, format: Int = 1, name: LocalizedText, blurb: LocalizedText,
                start: String, end: String, finds: [EventItem], visitor: EventVisitor? = nil,
                keepsake: EventItem? = nil, keepsakeAfter: Int = 5, decor: [PixelRect]? = nil) {
        self.id = id; self.version = version; self.format = format; self.name = name; self.blurb = blurb
        self.start = start; self.end = end; self.finds = finds; self.visitor = visitor
        self.keepsake = keepsake; self.keepsakeAfter = keepsakeAfter; self.decor = decor
    }

    /// Safe to show: a format this version understands, real dates in order, at least one find,
    /// no duplicate item ids, and a keepsake that can actually be earned within the event.
    public var isValid: Bool {
        guard format <= Self.supportedFormat, !id.isEmpty, name.isValid, blurb.isValid,
              let first = DayKey(start), let last = DayKey(end), first <= last,
              !finds.isEmpty, finds.allSatisfy(\.isValid) else { return false }
        let ids = finds.map(\.id) + (keepsake.map { [$0.id] } ?? [])
        guard Set(ids).count == ids.count else { return false }
        if let keepsake {
            guard keepsake.isValid, keepsakeAfter >= 1, keepsakeAfter <= first.days(to: last) + 1 else { return false }
        }
        if let decor {
            guard decor.count <= 400, decor.allSatisfy({ r in
                r.x >= 0 && r.y >= 0 && r.w > 0 && r.h > 0 && r.x + r.w <= 320 && r.y + r.h <= 240 && r.rgb <= 0xFFFFFF
            }) else { return false }
        }
        return true
    }

    public func isActive(on day: DayKey) -> Bool {
        guard let first = DayKey(start), let last = DayKey(end) else { return false }
        return first <= day && day <= last
    }

    /// Days left including today, or nil if the event isn't on today.
    public func daysLeft(on day: DayKey) -> Int? {
        guard isActive(on: day), let last = DayKey(end) else { return nil }
        return day.days(to: last) + 1
    }
}

/// A calendar day with no time or time zone, compared as YYYY-MM-DD.
public struct DayKey: Hashable, Comparable, Codable, Sendable, CustomStringConvertible {
    public let year: Int, month: Int, day: Int

    public init?(_ text: String) {
        let parts = text.split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        var c = DateComponents(); c.year = parts[0]; c.month = parts[1]; c.day = parts[2]
        guard let date = DayKey.gregorian.date(from: c),
              DayKey.gregorian.component(.day, from: date) == parts[2] else { return nil }   // rejects 31 April
        year = parts[0]; month = parts[1]; day = parts[2]
    }

    /// Today's day for someone in `calendar`'s time zone.
    public init(_ date: Date, calendar: Calendar) {
        let c = calendar.dateComponents([.year, .month, .day], from: date)
        year = c.year ?? 1970; month = c.month ?? 1; day = c.day ?? 1
    }

    public var description: String { String(format: "%04d-%02d-%02d", year, month, day) }

    public static func < (a: DayKey, b: DayKey) -> Bool { (a.year, a.month, a.day) < (b.year, b.month, b.day) }

    /// Whole days from this day to `other` (negative if `other` is earlier).
    public func days(to other: DayKey) -> Int {
        guard let a = date, let b = other.date else { return 0 }
        return DayKey.gregorian.dateComponents([.day], from: a, to: b).day ?? 0
    }

    /// The day `n` days later (or earlier, for a negative `n`).
    public func adding(days n: Int) -> DayKey {
        guard let date, let moved = DayKey.gregorian.date(byAdding: .day, value: n, to: date) else { return self }
        return DayKey(moved, calendar: DayKey.gregorian)
    }

    private var date: Date? {
        var c = DateComponents(); c.year = year; c.month = month; c.day = day
        return DayKey.gregorian.date(from: c)
    }

    private static let gregorian: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "UTC") ?? .current
        return c
    }()
}

/// What a player has from each event: kept across years, so a returning event picks up where you left off.
public struct EventProgress: Codable, Equatable, Sendable {
    /// Item ids you own, from any event. Owned items never go away.
    public private(set) var owned: Set<String> = []
    /// Goal days counted per event run, keyed "eventID@start", so each year's run starts fresh.
    public private(set) var goalDays: [String: Int] = [:]
    /// The last day counted per run, so one day never counts twice.
    public private(set) var lastCounted: [String: String] = [:]

    public init() {}

    public func owns(_ item: EventItem) -> Bool { owned.contains(item.id) }

    public func goalDays(in event: GameEvent) -> Int { goalDays[Self.runKey(event)] ?? 0 }

    /// The finds you still don't have, in the order they come.
    public func missing(in event: GameEvent) -> [EventItem] { event.finds.filter { !owned.contains($0.id) } }

    /// Count a goal day during `event` and return what it brings: the next find you don't have yet,
    /// and the keepsake once you've reached your goal on enough days. Counting the same day again gives nothing.
    public mutating func recordGoalDay(_ day: DayKey, in event: GameEvent) -> [EventItem] {
        guard event.isActive(on: day) else { return [] }
        let run = Self.runKey(event)
        guard lastCounted[run] != day.description else { return [] }
        lastCounted[run] = day.description
        let count = (goalDays[run] ?? 0) + 1
        goalDays[run] = count

        var gained: [EventItem] = []
        if let next = missing(in: event).first {
            owned.insert(next.id)
            gained.append(next)
        }
        if let keepsake = event.keepsake, count >= event.keepsakeAfter, !owned.contains(keepsake.id) {
            owned.insert(keepsake.id)
            gained.append(keepsake)
        }
        return gained
    }

    private static func runKey(_ event: GameEvent) -> String { "\(event.id)@\(event.start)" }
}

/// Which events are on, from the events the app knows about.
public enum EventCalendar {
    /// Events running on `day`, earliest end first, skipping any that aren't valid.
    public static func active(on day: DayKey, in events: [GameEvent]) -> [GameEvent] {
        events.filter { $0.isValid && $0.isActive(on: day) }
            .sorted { ($0.end, $0.id) < ($1.end, $1.id) }
    }

    /// The next valid event to start after `day`, for a "coming soon" line.
    public static func next(after day: DayKey, in events: [GameEvent]) -> GameEvent? {
        events.filter { $0.isValid && (DayKey($0.start).map { $0 > day } ?? false) }
            .min { ($0.start, $0.id) < ($1.start, $1.id) }
    }

    /// Joins events from several places (the app's own, a saved copy, CloudKit). For the same id,
    /// the highest version wins; invalid events are dropped so bad data never reaches the screen.
    public static func merge(_ lists: [GameEvent]...) -> [GameEvent] {
        var byID: [String: GameEvent] = [:]
        for event in lists.joined() where event.isValid {
            if let have = byID[event.id], have.version >= event.version { continue }
            byID[event.id] = event
        }
        return byID.values.sorted { ($0.start, $0.id) < ($1.start, $1.id) }
    }
}
