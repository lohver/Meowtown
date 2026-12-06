import XCTest
@testable import MeowtownCore

final class CuddleTests: XCTestCase {
    func testOnlyTheFirstFivePetsADayGrowTheBond() throws {
        var cuddles = CuddleDay()
        let day = try XCTUnwrap(DayKey("2027-01-04"))
        let counted = (1...8).map { _ in cuddles.pet(on: day) }
        XCTAssertEqual(counted, [true, true, true, true, true, false, false, false])
    }

    func testANewDayStartsAgain() throws {
        var cuddles = CuddleDay()
        let monday = try XCTUnwrap(DayKey("2027-01-04")), tuesday = try XCTUnwrap(DayKey("2027-01-05"))
        for _ in 0..<6 { _ = cuddles.pet(on: monday) }
        XCTAssertTrue(cuddles.pet(on: tuesday))
    }
}
