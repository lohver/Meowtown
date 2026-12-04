import Foundation

/// A piece of furniture or decoration in a room.
public struct RoomItem: Codable, Equatable, Identifiable, Sendable {
    public var id: String
    public var name: String
    /// Cat furniture adds seats for visitors. Decorations add none and never take a seat.
    public var seats: Int
    public var source: ItemSource

    public init(id: String, name: String, seats: Int = 0, source: ItemSource = .earned) {
        self.id = id
        self.name = name
        self.seats = seats
        self.source = source
    }
}

public struct Room: Codable, Equatable, Sendable {
    public var kind: RoomKind
    public var baseGuestSeats: Int
    public var items: [RoomItem]

    public init(kind: RoomKind, baseGuestSeats: Int, items: [RoomItem] = []) {
        self.kind = kind
        self.baseGuestSeats = baseGuestSeats
        self.items = items
    }

    /// Seats for visiting cats (Mochi doesn't need one).
    public var guestSeats: Int { baseGuestSeats + items.reduce(0) { $0 + $1.seats } }

    /// The starting house: living room with room for 3 guests, kitchen and bedroom with 1 each.
    public static let startingHouse: [Room] = [
        Room(kind: .livingRoom, baseGuestSeats: 3),
        Room(kind: .kitchen, baseGuestSeats: 1),
        Room(kind: .bedroom, baseGuestSeats: 1),
    ]
}

public enum Visits {
    /// Can a friend's cat arrive now? Needs a free seat and must be outside quiet hours (10 pm to 8 am by default).
    public static func canArrive(guestsNow: Int, seats: Int, hour: Int, quietHours: Bool = true) -> Bool {
        guard guestsNow < seats else { return false }
        if quietHours && (hour >= 22 || hour < 8) { return false }
        return true
    }

    /// Three or more guests make a cat party.
    public static func isParty(guests: Int) -> Bool { guests >= 3 }
}
