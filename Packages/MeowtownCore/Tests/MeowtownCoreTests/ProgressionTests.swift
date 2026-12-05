import XCTest
@testable import MeowtownCore

/// Plays out weeks of walking to check the house grows at the pace of habit formation (DECISIONS.md 2026-12-05):
/// a first room in the first week, then roughly day 21, day 42 and the attic around day 66, the average time a
/// new habit takes to stick (Lally and colleagues, UCL, 2010). Lighter walkers get there later but are never stuck.
final class ProgressionTests: XCTestCase {

    /// Days on which each room is finished, for a walker who reaches a 7,000 step goal on `goalDays` of the week
    /// (7,500 steps) and walks 4,000 steps on the others, putting every spare find into the next room.
    private func roomDays(goalDays: Set<Int>, offset: Int, days: Int = 400) -> [RoomKind: Int] {
        let goal = 7_000
        let schedule = FindSchedule.make(goal: goal, spreadAcrossGoal: true)
        let order: [RoomKind] = [.kitchen, .bedroom, .bathroom, .attic]
        var shelf = Shelf()
        var explore = 0
        var surprises = 0
        var built: [RoomKind: Int] = [:]
        var current = 0
        var build = RoomBuild(kind: order[0])
        for day in 1...days {
            let reachedGoal = goalDays.contains(day % 7)
            let steps = reachedGoal ? 7_500 : 4_000
            explore += steps
            let found = TownMap(exploreSteps: explore).foundLandmarks
            for threshold in schedule.crossed(from: 0, to: steps) {
                if let reward = threshold.reward {
                    shelf.add(reward)
                } else {
                    shelf.add(SurpriseRules.surprise(number: surprises, offset: offset, found: found))
                    surprises += 1
                }
            }
            while current < order.count {
                build.chipIn(from: &shelf)
                guard build.isComplete else { break }
                built[order[current]] = day
                current += 1
                if current < order.count { build = RoomBuild(kind: order[current]) }
            }
        }
        return built
    }

    func testTypicalWalkerBuildsAtTheHabitPace() {
        let weekdays: Set<Int> = [0, 1, 2, 3, 4]   // goal reached 5 days a week
        for offset in [0, 3, 7, 11, 42] {
            let days = roomDays(goalDays: weekdays, offset: offset)
            XCTAssertLessThanOrEqual(days[.kitchen] ?? 999, 7, "A first room in the first week (offset \(offset))")
            XCTAssertLessThanOrEqual(days[.bedroom] ?? 999, 28, "Bedroom by about three weeks (offset \(offset))")
            XCTAssertLessThanOrEqual(days[.bathroom] ?? 999, 60, "Bathroom by about six weeks (offset \(offset))")
            let attic = days[.attic] ?? 999
            XCTAssertTrue((50...85).contains(attic), "The attic around day 66, got \(attic) (offset \(offset))")
        }
    }

    func testLighterWalkersAreNeverStuck() {
        for pattern in [Set([0, 2, 4]), Set([1, 3, 5]), Set([5, 6]), Set([0])] {
            let days = roomDays(goalDays: pattern, offset: 5, days: 600)
            XCTAssertNotNil(days[.attic], "Walking on days \(pattern.sorted()) still finishes the house")
        }
        let threeDays = roomDays(goalDays: [0, 2, 4], offset: 5)
        XCTAssertLessThanOrEqual(threeDays[.attic] ?? 999, 160, "Three walking days a week finish within the habit range")
    }

    func testEveryDayWalkersStillHaveWeeksToGo() {
        let days = roomDays(goalDays: Set(0..<7), offset: 2)
        XCTAssertGreaterThanOrEqual(days[.attic] ?? 0, 35, "The house stays a goal for weeks, even walking every day")
    }
}
