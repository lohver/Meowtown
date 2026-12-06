import XCTest
@testable import MeowtownCore

final class EncounterTests: XCTestCase {
    private let toast = CatCatalogue.entry("toast")!   // test-only: the catalogue has Toast
    private let noodle = CatCatalogue.entry("noodle")!
    private let sunday = CatCatalogue.entry("sunday")!
    private func day(_ s: String) -> DayKey { DayKey(s)! }
    private func walk(steps: Int = 3_000, morning: Int = 0, goal: Int = 7_000, weekend: Bool = false, goalDays: Int = 0) -> WalkDay {
        WalkDay(steps: steps, stepsBeforeMorningCutoff: morning, goal: goal, isWeekend: weekend, isFirstGoalDay: false, goalDaysSoFar: goalDays)
    }

    func testAnEarlyWalkCanBringToast() {
        var p = EncounterProgress()
        let met = p.meet(from: [toast], on: day("2027-01-04"), walk: walk(morning: 1_200), roll: { 0 })
        XCTAssertEqual(met?.id, "toast")
    }

    func testNoEarlyWalkNoToast() {
        var p = EncounterProgress()
        XCTAssertNil(p.meet(from: [toast], on: day("2027-01-04"), walk: walk(morning: 400), roll: { 0 }))
        XCTAssertNil(p.misses["toast"], "a day that doesn't qualify isn't a miss")
    }

    func testCertainByTheThirdQualifyingWalk() {
        var p = EncounterProgress()
        let unlucky = { 0.999 }
        XCTAssertNil(p.meet(from: [toast], on: day("2027-01-04"), walk: walk(morning: 1_500), roll: unlucky))
        XCTAssertNil(p.meet(from: [toast], on: day("2027-01-05"), walk: walk(morning: 1_500), roll: unlucky))
        XCTAssertEqual(p.meet(from: [toast], on: day("2027-01-06"), walk: walk(morning: 1_500), roll: unlucky)?.id, "toast")
    }

    func testOneTryADay() {
        var p = EncounterProgress()
        let unlucky = { 0.999 }
        _ = p.meet(from: [toast], on: day("2027-01-04"), walk: walk(morning: 1_500), roll: unlucky)
        _ = p.meet(from: [toast], on: day("2027-01-04"), walk: walk(morning: 1_500), roll: unlucky)
        XCTAssertEqual(p.misses["toast"], 1)
    }

    func testOneNewCatADayAtMost() {
        var p = EncounterProgress()
        let bigWeekend = walk(steps: 11_000, morning: 1_500, weekend: true)
        let met = p.meet(from: [toast, noodle, sunday], on: day("2027-01-09"), walk: bigWeekend, roll: { 0 })
        XCTAssertEqual(met?.id, "toast")
        XCTAssertNil(p.lastTried["noodle"], "the others keep their try")
        // A second refresh the same day (the app opening runs two) brings no one else.
        XCTAssertNil(p.meet(from: [noodle, sunday], on: day("2027-01-09"), walk: bigWeekend, roll: { 0 }))
        XCTAssertEqual(p.meet(from: [noodle], on: day("2027-01-10"), walk: bigWeekend, roll: { 0 })?.id, "noodle")
    }

    func testOlderSavedProgressStillLoads() throws {
        let old = Data(#"{"misses":{"toast":1},"lastTried":{"toast":"2027-01-08"}}"#.utf8)
        let p = try JSONDecoder().decode(EncounterProgress.self, from: old)
        XCTAssertEqual(p.misses["toast"], 1)
        XCTAssertNil(p.lastMetDay)
    }

    func testBigDayAndWeekend() {
        var p = EncounterProgress()
        XCTAssertNil(p.meet(from: [noodle], on: day("2027-01-04"), walk: walk(steps: 9_000), roll: { 0 }))
        XCTAssertEqual(p.meet(from: [noodle], on: day("2027-01-05"), walk: walk(steps: 10_500), roll: { 0 })?.id, "noodle")
        XCTAssertEqual(p.meet(from: [sunday], on: day("2027-01-09"), walk: walk(steps: 7_200, weekend: true), roll: { 0 })?.id, "sunday")
    }

    func testCandidatesSkipCatsYouveMetAndOthersMeetElsewhere() {
        let ids = EncounterRules.walkCandidates(met: ["toast"], town: TownMap(exploreSteps: 0), region: "SG").map(\.id)
        XCTAssertFalse(ids.contains("toast"))
        XCTAssertTrue(ids.contains("noodle"))
        XCTAssertFalse(ids.contains("biscuit"), "Biscuit comes on the first goal day")
        XCTAssertTrue(ids.contains("singapura"), "your region's cat")
        XCTAssertLessThanOrEqual(ids.filter { id in CatCatalogue.residents.contains { $0.id == id } }.count, 1)
    }

    func testProgressRoundTrips() throws {
        var p = EncounterProgress()
        _ = p.meet(from: [toast], on: day("2027-01-04"), walk: walk(morning: 1_500), roll: { 0.999 })
        XCTAssertEqual(try JSONDecoder().decode(EncounterProgress.self, from: JSONEncoder().encode(p)), p)
    }
}
