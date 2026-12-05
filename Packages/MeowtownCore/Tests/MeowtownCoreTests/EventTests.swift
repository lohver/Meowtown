import XCTest
@testable import MeowtownCore

final class EventTests: XCTestCase {
    private func day(_ s: String) -> DayKey { DayKey(s)! }   // test-only: literals below are valid
    private let lny = BuiltInEvents.lunarNewYear2027

    func testBuiltInEventsAreValid() {
        for event in BuiltInEvents.all { XCTAssertTrue(event.isValid, event.id) }
    }

    func testDayKeyParsesAndRejectsBadDates() {
        XCTAssertEqual(DayKey("2027-02-06")?.description, "2027-02-06")
        XCTAssertNil(DayKey("2027-04-31"))
        XCTAssertNil(DayKey("2027-13-01"))
        XCTAssertNil(DayKey("soon"))
        XCTAssertEqual(day("2027-02-01").days(to: day("2027-02-20")), 19)
        XCTAssertTrue(day("2026-12-31") < day("2027-01-01"))
    }

    func testActiveOnlyBetweenStartAndEndInclusive() {
        XCTAssertFalse(lny.isActive(on: day("2027-01-31")))
        XCTAssertTrue(lny.isActive(on: day("2027-02-01")))
        XCTAssertTrue(lny.isActive(on: day("2027-02-20")))
        XCTAssertFalse(lny.isActive(on: day("2027-02-21")))
        XCTAssertEqual(lny.daysLeft(on: day("2027-02-20")), 1)
        XCTAssertNil(lny.daysLeft(on: day("2027-03-01")))
        XCTAssertEqual(EventCalendar.active(on: day("2027-02-10"), in: BuiltInEvents.all).map(\.id), ["lunarNewYear"])
        XCTAssertEqual(EventCalendar.next(after: day("2027-01-25"), in: BuiltInEvents.all)?.id, "lunarNewYear")
    }

    func testOneFindPerGoalDayInOrderThenTheKeepsake() {
        var progress = EventProgress()
        var gained: [String] = []
        for d in 1...8 {
            gained += progress.recordGoalDay(day(String(format: "2027-02-%02d", d)), in: lny).map(\.id)
        }
        XCTAssertEqual(gained, ["lny.mandarin", "lny.redPacket", "lny.plumBlossom", "lny.drum", "lny.knot", "lny.goat"])
        XCTAssertEqual(progress.goalDays(in: lny), 8)
        XCTAssertTrue(progress.missing(in: lny).isEmpty)
    }

    func testTheSameDayNeverCountsTwice() {
        var progress = EventProgress()
        XCTAssertEqual(progress.recordGoalDay(day("2027-02-02"), in: lny).count, 1)
        XCTAssertEqual(progress.recordGoalDay(day("2027-02-02"), in: lny).count, 0)
        XCTAssertEqual(progress.goalDays(in: lny), 1)
    }

    func testNothingOutsideTheEvent() {
        var progress = EventProgress()
        XCTAssertTrue(progress.recordGoalDay(day("2027-03-01"), in: lny).isEmpty)
        XCTAssertEqual(progress.goalDays(in: lny), 0)
    }

    func testMissedItemsComeBackNextYearAndOwnedOnesStay() {
        var progress = EventProgress()
        _ = progress.recordGoalDay(day("2027-02-03"), in: lny)
        _ = progress.recordGoalDay(day("2027-02-04"), in: lny)
        var nextYear = lny
        nextYear.start = "2028-01-24"; nextYear.end = "2028-02-11"
        XCTAssertEqual(progress.goalDays(in: nextYear), 0, "each year's run counts afresh")
        let gained = progress.recordGoalDay(day("2028-01-25"), in: nextYear).map(\.id)
        XCTAssertEqual(gained, ["lny.plumBlossom"], "you keep what you found and carry on with what you missed")
    }

    func testInvalidEventsAreDropped() {
        var newerFormat = lny; newerFormat.id = "future"; newerFormat.format = GameEvent.supportedFormat + 1
        var backwards = lny; backwards.id = "backwards"; backwards.start = "2027-03-01"
        var noFinds = lny; noFinds.id = "empty"; noFinds.finds = []
        var badArt = lny; badArt.id = "badArt"; badArt.finds[0].art = [PixelRect(10, 10, 10, 10, 0xFFFFFF)]
        var duplicate = lny; duplicate.id = "dup"; duplicate.finds[1].id = duplicate.finds[0].id
        var unearnable = lny; unearnable.id = "unearnable"; unearnable.keepsakeAfter = 30
        var noEnglish = lny; noEnglish.id = "noEnglish"; noEnglish.name = LocalizedText(" ")
        for event in [newerFormat, backwards, noFinds, badArt, duplicate, unearnable, noEnglish] {
            XCTAssertFalse(event.isValid, event.id)
        }
        XCTAssertEqual(EventCalendar.merge([backwards, noFinds], BuiltInEvents.all).map(\.id), ["lunarNewYear"])
    }

    func testMergeKeepsTheHighestVersion() {
        var fixed = lny; fixed.version = 2; fixed.blurb = LocalizedText("Corrected words.")
        let merged = EventCalendar.merge(BuiltInEvents.all, [fixed])
        XCTAssertEqual(merged.count, 1)
        XCTAssertEqual(merged.first?.version, 2)
        XCTAssertEqual(EventCalendar.merge([fixed], BuiltInEvents.all).first?.version, 2, "order doesn't matter")
    }

    func testWordsFallBackToEnglish() {
        let text = LocalizedText("Lantern", others: ["zh-Hans": "灯笼", "ms": "Tanglung"])
        XCTAssertEqual(text.resolved(for: ["ms-SG"]), "Tanglung")
        XCTAssertEqual(text.resolved(for: ["zh-Hans"]), "灯笼")
        XCTAssertEqual(text.resolved(for: ["fr"]), "Lantern")
    }

    func testEventsRoundTripThroughJSON() throws {
        let data = try JSONEncoder().encode(BuiltInEvents.all)
        XCTAssertEqual(try JSONDecoder().decode([GameEvent].self, from: data), BuiltInEvents.all)
        let progress = { () -> EventProgress in var p = EventProgress(); _ = p.recordGoalDay(DayKey("2027-02-02")!, in: self.lny); return p }()
        XCTAssertEqual(try JSONDecoder().decode(EventProgress.self, from: JSONEncoder().encode(progress)), progress)
    }

    func testVisitorCoatIsARealCoat() {
        for event in BuiltInEvents.all { if let v = event.visitor { XCTAssertNotNil(Coat(rawValue: v.coat)) } }
    }
}
