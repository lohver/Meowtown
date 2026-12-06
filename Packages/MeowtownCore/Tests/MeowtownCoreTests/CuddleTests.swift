import XCTest
@testable import MeowtownCore

final class CareDayTests: XCTestCase {
    func testThreeHeartsADayAtMost() throws {
        var care = CareDay()
        let day = try XCTUnwrap(DayKey("2027-01-04"))
        XCTAssertTrue(care.earn(.cuddle, on: day))
        XCTAssertFalse(care.earn(.cuddle, on: day), "More cuddles are lovely but add nothing")
        XCTAssertTrue(care.earn(.walk, on: day))
        XCTAssertTrue(care.earn(.treatOrPlay, on: day))
        XCTAssertEqual(care.hearts(on: day), 3)
    }

    func testANewDayStartsAgain() throws {
        var care = CareDay()
        let monday = try XCTUnwrap(DayKey("2027-01-04")), tuesday = try XCTUnwrap(DayKey("2027-01-05"))
        _ = care.earn(.walk, on: monday)
        XCTAssertFalse(care.has(.walk, on: tuesday))
        XCTAssertTrue(care.earn(.walk, on: tuesday))
        XCTAssertEqual(care.hearts(on: tuesday), 1)
    }

    func testLevelsTakeAWhile() {
        XCTAssertEqual(Bond(points: 6).level, 1)
        XCTAssertEqual(Bond(points: 7).level, 2)
        XCTAssertEqual(Bond(points: 45).levelName, "Best buddies")
        XCTAssertEqual(Bond(points: 44).pointsToNextLevel, 1)
    }
}
