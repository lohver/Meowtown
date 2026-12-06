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

    func testWalkBondCountsTheWholeDayNotEachRead() throws {
        var bond = BondDay()
        let day = try XCTUnwrap(DayKey("2027-01-04"))
        // Steps come in small reads; 300 at a time used to give nothing.
        var steps = 0
        for _ in 0..<10 {
            steps += 300
            bond.add(bond.walkPointsDue(steps: steps, on: day), from: .walk, on: day)
        }
        XCTAssertEqual(bond.walks, 6, "3,000 steps is 6 points")
        bond.add(1, from: .cuddle, on: day)
        XCTAssertEqual(bond.total, 7)
        let next = try XCTUnwrap(DayKey("2027-01-05"))
        XCTAssertEqual(bond.walkPointsDue(steps: 1_000, on: next), 2, "A new day starts again")
    }

    func testLevelsTakeAWhile() {
        XCTAssertEqual(Bond(points: 99).level, 1)
        XCTAssertEqual(Bond(points: 100).level, 2)
        XCTAssertEqual(Bond(points: 99).pointsToNextLevel, 1)
    }
}
