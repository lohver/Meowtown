import XCTest
@testable import MeowtownCore

final class IdleBehaviourTests: XCTestCase {
    func testAnHourHasPlentyOfVariety() {
        var kinds: Set<String> = []
        for second in stride(from: 0.0, to: 3_600, by: 2) {
            kinds.insert("\(IdleBehaviour.state(at: 800_000_000 + second).kind)")
        }
        for expected in ["sit", "walk", "loaf", "nap", "stretch"] {
            XCTAssertTrue(kinds.contains(expected), "Expected some \(expected) in an hour, got \(kinds.sorted())")
        }
    }

    func testTheCatNeverJumpsAcrossTheRoom() {
        var last = IdleBehaviour.state(at: 800_000_000).x
        for tenth in 1..<36_000 {
            let x = IdleBehaviour.state(at: 800_000_000 + Double(tenth) / 10).x
            XCTAssertLessThan(abs(x - last), 0.06, "Moved too far in a tenth of a second at \(tenth)")
            last = x
        }
    }

    func testPositionsStayOnTheFloor() {
        for second in stride(from: 0.0, to: 7_200, by: 3) {
            let x = IdleBehaviour.state(at: 900_000_000 + second).x
            XCTAssertTrue((0...1).contains(x))
        }
    }
}
