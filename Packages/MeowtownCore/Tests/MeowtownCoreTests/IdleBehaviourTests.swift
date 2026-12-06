import XCTest
@testable import MeowtownCore

final class IdleBehaviourTests: XCTestCase {
    private var calendar: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.timeZone = TimeZone(identifier: "Asia/Singapore") ?? .current
        return c
    }()

    /// Midnight at the start of a test day, as a reference-date time.
    private func midnight(_ day: Int) -> TimeInterval {
        let start = calendar.date(from: DateComponents(year: 2027, month: 1, day: day)) ?? Date()
        return start.timeIntervalSinceReferenceDate
    }

    func testAWeekHasEverythingCatsDo() {
        var kinds: Set<String> = []
        for day in 4...10 {
            for second in stride(from: 0.0, to: 86_400, by: 2) {
                kinds.insert("\(IdleBehaviour.state(at: midnight(day) + second, calendar: calendar).kind)")
            }
        }
        for expected in ["sit", "lookAround", "walk", "loaf", "nap", "stretch", "eat", "drink", "play", "zoomies"] {
            XCTAssertTrue(kinds.contains(expected), "Expected some \(expected) in a week, got \(kinds.sorted())")
        }
    }

    func testTheCatNeverJumps() {
        // Every tenth of a second for two whole days, across midnight, room changes and bedtime.
        for changes in [[], [6, 11, 13, 17]] {
            var last = IdleBehaviour.state(at: midnight(4), roomChangeHours: changes, calendar: calendar).x
            for tenth in 1..<(2 * 864_000) {
                let x = IdleBehaviour.state(at: midnight(4) + Double(tenth) / 10, roomChangeHours: changes, calendar: calendar).x
                // Zoomies are fast, but still a run, not a jump.
                if abs(x - last) >= 0.1 {
                    XCTFail("Moved \(abs(x - last)) in a tenth of a second at \(tenth / 10)s with changes \(changes)")
                    return
                }
                last = x
            }
        }
    }

    func testNapsAreLongAndNightsAreForSleeping() {
        for second in stride(from: 0.0, to: 5 * 3_600, by: 60) {
            XCTAssertEqual(IdleBehaviour.state(at: midnight(5) + second, calendar: calendar).kind, .nap, "Asleep at night")
        }
        XCTAssertEqual(IdleBehaviour.state(at: midnight(5) + 23.5 * 3_600, calendar: calendar).kind, .nap)
        // Daytime naps last at least 20 minutes.
        for day in 4...10 {
            let plan = IdleBehaviour.plan(day: Int((midnight(day) / 86_400).rounded()), changes: [])
            for segment in plan where segment.kind == .nap {
                XCTAssertGreaterThanOrEqual(segment.duration, 1_200)
            }
            for segment in plan where segment.kind == .loaf {
                XCTAssertGreaterThanOrEqual(segment.duration, 180)
            }
        }
    }

    func testBowlsAndRoomChanges() {
        let day = Int((midnight(6) / 86_400).rounded())
        let plan = IdleBehaviour.plan(day: day, changes: [11, 17])
        for segment in plan where segment.kind == .eat { XCTAssertEqual(segment.fromX, IdleBehaviour.foodSpot) }
        for segment in plan where segment.kind == .drink { XCTAssertEqual(segment.fromX, IdleBehaviour.waterSpot) }
        // At a room change the cat is at the left edge, the door, both leaving and arriving.
        for hour in [11, 17] {
            let at = midnight(6) + Double(hour) * 3_600
            XCTAssertEqual(IdleBehaviour.state(at: at - 0.01, roomChangeHours: [11, 17], calendar: calendar).x, 0, accuracy: 0.01)
            XCTAssertEqual(IdleBehaviour.state(at: at + 0.01, roomChangeHours: [11, 17], calendar: calendar).x, 0, accuracy: 0.01)
        }
        // And the plan has no gaps.
        for (a, b) in zip(plan, plan.dropFirst()) { XCTAssertEqual(a.end, b.start, accuracy: 0.001) }
    }

    func testPositionsStayOnTheFloor() {
        for second in stride(from: 0.0, to: 86_400, by: 3) {
            let x = IdleBehaviour.state(at: midnight(7) + second, calendar: calendar).x
            XCTAssertTrue((0...1).contains(x))
        }
    }
}
