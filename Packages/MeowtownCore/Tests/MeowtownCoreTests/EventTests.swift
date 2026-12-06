import XCTest
@testable import MeowtownCore

final class EventTests: XCTestCase {
    private func day(_ s: String) -> DayKey { DayKey(s)! }   // test-only: literals below are valid
    private let lny = BuiltInEvents.lunarNewYear2027

    func testBuiltInEventsAreValid() {
        for event in BuiltInEvents.all { XCTAssertTrue(event.isValid, event.id) }
    }

    func testBuiltInEventsNeverOverlapAndIdsAreUnique() {
        let events = EventCalendar.merge(BuiltInEvents.all)
        XCTAssertEqual(events.count, BuiltInEvents.all.count, "every built-in event is valid and has its own id")
        for (a, b) in zip(events, events.dropFirst()) {
            XCTAssertLessThan(DayKey(a.end)!, DayKey(b.start)!, "\(a.id) runs into \(b.id)")
        }
    }

    func testOneEventEachMonthOfTheFirstYear() {
        // Spot checks against the calendar in docs/EVENTS.md.
        let on = { (d: String) in EventCalendar.active(on: self.day(d), in: BuiltInEvents.all).first?.id }
        XCTAssertEqual(on("2027-02-06"), "lunarNewYear")
        XCTAssertEqual(on("2027-04-20"), "gardenWeek2027")
        XCTAssertEqual(on("2027-05-05"), "thankYouWeek2027")
        XCTAssertEqual(on("2027-06-10"), "rainyDays2027")
        XCTAssertEqual(on("2027-08-08"), "catDay2027")
        XCTAssertEqual(on("2027-09-15"), "midAutumn2027")
        XCTAssertEqual(on("2027-10-31"), "pumpkinPatch2027")
        XCTAssertEqual(on("2027-12-25"), "winterLights2027")
        XCTAssertEqual(on("2028-01-15"), "anniversary2028")
        XCTAssertEqual(on("2028-01-26"), "lunarNewYear2028")
        XCTAssertNil(on("2027-03-15"))
    }

    func testLunarNewYearReturnsWithWhatYouMissed() {
        var progress = EventProgress()
        for d in 1...3 { _ = progress.recordGoalDay(day("2027-02-0\(d)"), in: lny) }
        let next = BuiltInEvents.lunarNewYear2028
        let gained = progress.recordGoalDay(day("2028-01-21"), in: next).map(\.id)
        XCTAssertEqual(gained, ["lny.drum"], "the same items return, picking up after the three you found")
    }

    func testDayKeyParsesAndRejectsBadDates() {
        XCTAssertEqual(DayKey("2027-02-06")?.description, "2027-02-06")
        XCTAssertNil(DayKey("2027-04-31"))
        XCTAssertNil(DayKey("2027-13-01"))
        XCTAssertNil(DayKey("soon"))
        XCTAssertEqual(day("2027-02-01").days(to: day("2027-02-20")), 19)
        XCTAssertTrue(day("2026-12-31") < day("2027-01-01"))
        XCTAssertEqual(day("2027-02-27").adding(days: 2).description, "2027-03-01")
        XCTAssertEqual(day("2027-01-01").adding(days: -1).description, "2026-12-31")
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
        XCTAssertEqual(EventCalendar.merge([backwards, noFinds], BuiltInEvents.all).map(\.id),
                       EventCalendar.merge(BuiltInEvents.all).map(\.id))
    }

    func testMergeKeepsTheHighestVersion() {
        var fixed = lny; fixed.version = 2; fixed.blurb = LocalizedText("Corrected words.")
        let merged = EventCalendar.merge(BuiltInEvents.all, [fixed])
        XCTAssertEqual(merged.count, BuiltInEvents.all.count)
        XCTAssertEqual(merged.first { $0.id == lny.id }?.version, 2)
        XCTAssertEqual(EventCalendar.merge([fixed], BuiltInEvents.all).first { $0.id == lny.id }?.version, 2, "order doesn't matter")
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

    func testDecorStaysInsideTheRoom() {
        for event in BuiltInEvents.all { XCTAssertFalse(event.decor?.isEmpty ?? true, "\(event.id) decorates the room") }
        var bad = lny; bad.id = "bad"; bad.decor = [PixelRect(310, 0, 20, 4, 0xFFFFFF)]
        XCTAssertFalse(bad.isValid)
    }

    func testVisitorCoatIsARealCoat() {
        for event in BuiltInEvents.all { if let v = event.visitor { XCTAssertNotNil(Coat(rawValue: v.coat)) } }
    }
}
