import Foundation

/// What the daily goal counts.
public enum GoalMeasure: String, Codable, CaseIterable, Sendable {
    case steps, distance, wheelchairPushes
}

public struct DailyGoal: Codable, Equatable, Sendable {
    public var target: Int
    public var measure: GoalMeasure

    public init(target: Int, measure: GoalMeasure = .steps) {
        self.target = target
        self.measure = measure
    }

    /// How far through the goal you are. Steps and pushes count together; distance is in metres.
    public func progress(steps: Int, metres: Int) -> Double {
        guard target > 0 else { return 0 }
        let done = measure == .distance ? metres : steps
        return min(1, Double(done) / Double(target))
    }

    public func isReached(steps: Int, metres: Int) -> Bool { progress(steps: steps, metres: metres) >= 1 }

    /// Sensible limits for each measure. Distance is in metres.
    public static func range(for measure: GoalMeasure) -> ClosedRange<Int> {
        measure == .distance ? 1_000...30_000 : 1_000...30_000
    }

    public static func step(for measure: GoalMeasure) -> Int { measure == .distance ? 500 : 500 }

    /// The gentle goal suggested on day one, from the last two weeks of daily totals.
    /// Rounded to the nearest 500, never below 3,000. No history gives 5,000.
    public static func suggested(fromRecentDailyTotals totals: [Int]) -> DailyGoal {
        let days = totals.filter { $0 > 0 }
        guard !days.isEmpty else { return DailyGoal(target: 5_000) }
        let average = Double(days.reduce(0, +)) / Double(days.count)
        let rounded = Int((average / 500).rounded()) * 500
        return DailyGoal(target: max(3_000, rounded))
    }
}

/// One of the moments in a day when Mochi brings something back.
public struct FindThreshold: Equatable, Sendable {
    public var steps: Int
    public var reward: FindKind?   // nil means the goal surprise

    public init(steps: Int, reward: FindKind?) {
        self.steps = steps
        self.reward = reward
    }
}

public struct FindSchedule: Equatable, Sendable {
    /// Finds up to and including the goal. The last one is the goal surprise.
    public var thresholds: [FindThreshold]
    /// Bonus finds after the goal: one for each extra 3,000 steps, two a day at most, and only the lighter finds
    /// (leaf, flower, twig, shell), so walking further is noticed without rushing rooms and buildings, which are
    /// paced to habit forming (Alvin agreed, 2026-12-07).
    public var bonus: [FindThreshold] = []

    public static let bonusEvery = 3_000
    public static let bonusKinds: [FindKind] = [.leaf, .flower, .twig, .shell]

    /// Adds the bonus finds after the goal. `day` turns which light finds they are from day to day.
    public func withBonus(goal: Int, day: Int) -> FindSchedule {
        var copy = self
        let kinds = FindSchedule.bonusKinds
        let start = ((day % kinds.count) + kinds.count) % kinds.count
        copy.bonus = (1...2).map { i in
            FindThreshold(steps: goal + i * FindSchedule.bonusEvery, reward: kinds[(start + i - 1) % kinds.count])
        }
        return copy
    }

    /// Default: fish at 2,000, yarn at 5,000, the surprise at the goal.
    /// With `spreadAcrossGoal`, thresholds sit at 30%, 70% and 100% of the goal.
    public static func make(goal: Int, spreadAcrossGoal: Bool) -> FindSchedule {
        if spreadAcrossGoal {
            return FindSchedule(thresholds: [
                FindThreshold(steps: Int(Double(goal) * 0.3), reward: .fish),
                FindThreshold(steps: Int(Double(goal) * 0.7), reward: .yarn),
                FindThreshold(steps: goal, reward: nil),
            ])
        }
        var list: [FindThreshold] = []
        if 2_000 < goal { list.append(FindThreshold(steps: 2_000, reward: .fish)) }
        if 5_000 < goal { list.append(FindThreshold(steps: 5_000, reward: .yarn)) }
        list.append(FindThreshold(steps: goal, reward: nil))
        return FindSchedule(thresholds: list)
    }

    /// Thresholds crossed when steps for finds go from `old` to `new`.
    public func crossed(from old: Int, to new: Int) -> [FindThreshold] {
        (thresholds + bonus).filter { $0.steps > old && $0.steps <= new }
    }

    /// The next threshold not yet reached, if any.
    public func next(after steps: Int) -> FindThreshold? {
        (thresholds + bonus).first { $0.steps > steps }
    }
}

/// Steps that count towards finds. Running steps count double (Zoomies); the goal itself uses plain steps.
public func findSteps(walking: Int, running: Int) -> Int {
    walking + running * 2
}
