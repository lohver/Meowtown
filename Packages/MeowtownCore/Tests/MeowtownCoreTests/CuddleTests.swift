import XCTest
@testable import MeowtownCore

final class CareDayTests: XCTestCase {
    func testThreeHeartsADayAtMost() throws {
        var care = CareDay()
        let day = try XCTUnwrap(DayKey("2027-01-04"))
        XCTAssertTrue(care.earn(.pet, on: day))
        XCTAssertFalse(care.earn(.pet, on: day), "More pets are lovely but add nothing")
        XCTAssertTrue(care.earn(.play, on: day))
        XCTAssertTrue(care.earn(.treat, on: day))
        XCTAssertEqual(care.hearts(on: day), 3)
    }

    func testANewDayStartsAgain() throws {
        var care = CareDay()
        let monday = try XCTUnwrap(DayKey("2027-01-04")), tuesday = try XCTUnwrap(DayKey("2027-01-05"))
        _ = care.earn(.treat, on: monday)
        XCTAssertFalse(care.has(.treat, on: tuesday))
        XCTAssertTrue(care.earn(.treat, on: tuesday))
        XCTAssertEqual(care.hearts(on: tuesday), 1)
    }

    func testOldPointsKeepTheirLevel() {
        XCTAssertEqual(Bond.fromLegacyPoints(0).points, 0)
        // 200 points was halfway through level 2 (100 to 300); in hearts that's halfway from 7 to 21.
        XCTAssertEqual(Bond.fromLegacyPoints(200).points, 14)
        XCTAssertEqual(Bond.fromLegacyPoints(600).level, 4)
        XCTAssertEqual(Bond.fromLegacyPoints(5_000).level, 7)
        for points in stride(from: 0, through: 3_000, by: 50) {
            let old = (Bond.legacyThresholds.lastIndex { points >= $0 } ?? 0) + 1
            XCTAssertEqual(Bond.fromLegacyPoints(points).level, old, "\(points) points keeps level \(old)")
        }
    }

    func testPlayEnergySaysHowFarToTheNextPlay() {
        var energy = PlayEnergy(plays: 1)
        XCTAssertNil(energy.stepsToNextPlay)
        energy.play()
        XCTAssertEqual(energy.stepsToNextPlay, 1_000)
        energy.addSteps(350)
        XCTAssertEqual(energy.stepsToNextPlay, 650)
        energy.addSteps(650)
        XCTAssertNil(energy.stepsToNextPlay)
    }

    func testLevelsTakeAWhile() {
        XCTAssertEqual(Bond(points: 6).level, 1)
        XCTAssertEqual(Bond(points: 7).level, 2)
        XCTAssertEqual(Bond(points: 45).levelName, "Best buddies")
        XCTAssertEqual(Bond(points: 44).pointsToNextLevel, 1)
    }
}
