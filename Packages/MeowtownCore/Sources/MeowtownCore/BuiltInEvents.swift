import Foundation

/// Events that ship inside the app, so the feature works offline and never looks empty if CloudKit can't be
/// reached. Later events arrive as data (docs/EVENTS.md); a CloudKit copy with a higher version replaces these.
public enum BuiltInEvents {
    public static let all: [GameEvent] = [lunarNewYear2027]

    /// Lunar New Year falls on 6 February 2027 (Year of the Goat); the Lantern Festival closes it on 20 February.
    /// The event opens a few days before, while people are getting ready.
    public static let lunarNewYear2027 = GameEvent(
        id: "lunarNewYear",
        version: 1,
        name: LocalizedText("Lunar New Year"),
        blurb: LocalizedText("Red lanterns are going up all over town. Reach your goal to find something festive each day."),
        start: "2027-02-01",
        end: "2027-02-20",
        finds: [
            EventItem(id: "lny.mandarin", name: LocalizedText("Mandarin orange"), art: [
                PixelRect(4, 5, 8, 8, 0xE8862A), PixelRect(5, 4, 6, 10, 0xE8862A), PixelRect(6, 6, 2, 2, 0xF6B26B),
                PixelRect(7, 2, 2, 2, 0x3B6D11), PixelRect(9, 2, 3, 2, 0x639922)]),
            EventItem(id: "lny.redPacket", name: LocalizedText("Red packet"), art: [
                PixelRect(4, 2, 8, 12, 0xC8312F), PixelRect(4, 2, 8, 3, 0xA8241F), PixelRect(7, 6, 2, 2, 0xF2C14E),
                PixelRect(6, 9, 4, 1, 0xF2C14E)]),
            EventItem(id: "lny.plumBlossom", name: LocalizedText("Plum blossom"), art: [
                PixelRect(3, 11, 10, 1, 0x6E4529), PixelRect(9, 7, 1, 4, 0x6E4529), PixelRect(4, 8, 3, 3, 0xF4C0D1),
                PixelRect(5, 9, 1, 1, 0xD4537E), PixelRect(10, 4, 3, 3, 0xF4C0D1), PixelRect(11, 5, 1, 1, 0xD4537E)]),
            EventItem(id: "lny.drum", name: LocalizedText("Little drum"), art: [
                PixelRect(4, 5, 8, 7, 0xC8312F), PixelRect(4, 4, 8, 1, 0xF2C14E), PixelRect(4, 12, 8, 1, 0xF2C14E),
                PixelRect(5, 6, 1, 5, 0xF6E3C6), PixelRect(10, 6, 1, 5, 0xF6E3C6)]),
            EventItem(id: "lny.knot", name: LocalizedText("Lucky knot"), art: [
                PixelRect(7, 1, 2, 3, 0xC8312F), PixelRect(5, 4, 6, 6, 0xC8312F), PixelRect(7, 6, 2, 2, 0xF2C14E),
                PixelRect(6, 10, 1, 4, 0xC8312F), PixelRect(9, 10, 1, 4, 0xC8312F)]),
        ],
        visitor: EventVisitor(name: LocalizedText("Ang Ang"),
                              note: LocalizedText("Dances in on big walking days"), coat: Coat.orangeWhite.rawValue),
        keepsake: EventItem(id: "lny.goat", name: LocalizedText("Golden goat"), art: [
            PixelRect(4, 6, 8, 5, 0xF2C14E), PixelRect(10, 3, 4, 4, 0xF2C14E), PixelRect(13, 2, 1, 2, 0xBA7517),
            PixelRect(11, 2, 1, 1, 0xBA7517), PixelRect(4, 11, 1, 3, 0xBA7517), PixelRect(6, 11, 1, 3, 0xBA7517),
            PixelRect(9, 11, 1, 3, 0xBA7517), PixelRect(11, 11, 1, 3, 0xBA7517), PixelRect(12, 4, 1, 1, 0x3B2A2A)]),
        keepsakeAfter: 7
    )
}
