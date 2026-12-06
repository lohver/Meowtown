import Foundation

/// What your cat gets up to while you watch the room, planned like a real cat's day (Alvin: logical and realistic,
/// never jumping to another spot, naps that last, and more to do: eating, drinking, playing, zoomies).
///
/// Each day is planned from the date alone, so every screen showing the room agrees and nothing is stored. The cat
/// sleeps from 11pm to just before 6am, wakes with a stretch, and then strings together things cats do: sitting and
/// watching, looking round, loafing, long naps (followed by a stretch), meals at the food bowl, sips at the water bowl,
/// batting a ball of yarn, and now and then a burst of zoomies. The cat only ever changes place by walking (or
/// running), so it never jumps. When the cat moves to another room (`roomChangeHours`) it walks out at the left edge
/// and comes in at the left edge of the next room; at bedtime it walks back to its sleeping spot.
public enum IdleBehaviour {
    public enum Kind: Equatable, Sendable {
        /// Sitting, blinking now and then.
        case sit
        /// Sitting and looking the other way.
        case lookAround
        /// Walking across the floor to a new spot.
        case walk
        /// Lying down, eyes open, tail flicking.
        case loaf
        /// Curled up asleep.
        case nap
        /// A big stretch, front paws out.
        case stretch
        /// Eating at the food bowl, on the left of the floor.
        case eat
        /// Drinking at the water bowl, on the right of the floor.
        case drink
        /// Batting a ball of yarn about.
        case play
        /// Racing across the room and back.
        case zoomies
    }

    public struct State: Equatable, Sendable {
        public var kind: Kind
        /// Where the cat is across the floor, from 0 (left spot) to 1 (right spot).
        public var x: Double
        public var facingLeft: Bool
        /// 0 or 1, for the walking legs, a head bob or the tail flick.
        public var frame: Int
        /// While playing: where the ball of yarn is, on the same 0 to 1 scale.
        public var toyX: Double?
    }

    /// For thoughts and other things that come round every so often.
    public static let moment: TimeInterval = 14
    /// Seconds to walk the whole floor, and to race it.
    public static let walkAcross: TimeInterval = 6
    public static let runAcross: TimeInterval = 1.3
    /// Where the cat sleeps at night, and the bowls.
    public static let sleepSpot = 0.45
    public static let foodSpot = 0.0
    public static let waterSpot = 1.0
    /// Bedtime and waking up, in seconds after midnight.
    public static let bedtime: TimeInterval = 23 * 3_600
    public static let wakeUp: TimeInterval = 5 * 3_600 + 50 * 60

    static let spots: [Double] = [0.1, 0.3, 0.55, 0.8, 0.95]
    /// One bat of the yarn there and back; plays last whole bats, so the cat ends where it started.
    static let playPeriod: TimeInterval = 4

    // MARK: - The plan

    struct Segment: Equatable {
        var kind: Kind
        var start: TimeInterval
        var duration: TimeInterval
        var fromX: Double
        var toX: Double
        var end: TimeInterval { start + duration }
    }

    /// The cat's state at a moment. `roomChangeHours` are the hours the cat moves to another room.
    public static func state(at time: TimeInterval, roomChangeHours: [Int] = [], calendar: Calendar = .current) -> State {
        let date = Date(timeIntervalSinceReferenceDate: time)
        let midnight = calendar.startOfDay(for: date)
        let seconds = time - midnight.timeIntervalSinceReferenceDate
        let day = Int((midnight.timeIntervalSinceReferenceDate / 86_400).rounded())
        if seconds < wakeUp || seconds >= bedtime {
            return State(kind: .nap, x: sleepSpot, facingLeft: false, frame: Int(seconds / 0.75) % 2)
        }
        let plan = cache.plan(day: day, changes: roomChangeHours)
        guard let segment = find(seconds, in: plan) else {
            return State(kind: .sit, x: sleepSpot, facingLeft: false, frame: 0)
        }
        return describe(segment, at: seconds - segment.start)
    }

    static func find(_ seconds: TimeInterval, in plan: [Segment]) -> Segment? {
        var lo = 0, hi = plan.count - 1
        while lo <= hi {
            let mid = (lo + hi) / 2
            if seconds < plan[mid].start { hi = mid - 1 } else if seconds >= plan[mid].end { lo = mid + 1 } else { return plan[mid] }
        }
        return plan.last.flatMap { seconds >= $0.end ? $0 : nil }
    }

    static func describe(_ s: Segment, at into: TimeInterval) -> State {
        let p = s.duration > 0 ? min(1, max(0, into / s.duration)) : 1
        switch s.kind {
        case .walk:
            return State(kind: .walk, x: s.fromX + (s.toX - s.fromX) * p, facingLeft: s.toX < s.fromX,
                         frame: Int(into / 0.3) % 2)
        case .zoomies:
            // Out to the far side and back, at a run.
            let far = s.fromX < 0.5 ? 1.0 : 0.0
            let out = p < 0.5
            let q = out ? p * 2 : (p - 0.5) * 2
            let x = out ? s.fromX + (far - s.fromX) * q : far + (s.fromX - far) * q
            let goingLeft = out ? far < s.fromX : s.fromX < far
            return State(kind: .zoomies, x: x, facingLeft: goingLeft, frame: Int(into / 0.12) % 2)
        case .play:
            // Batting the yarn back and forth in front of them, ending where they started.
            let phase = into / playPeriod * 2 * .pi
            let x = min(1, max(0, s.fromX + 0.08 * sin(phase)))
            let left = cos(phase) < 0
            let toy = min(1, max(0, x + (left ? -0.1 : 0.32) + 0.03 * sin(phase * 3)))
            return State(kind: .play, x: x, facingLeft: left, frame: Int(into / 0.25) % 2, toyX: toy)
        case .eat:
            return State(kind: .eat, x: s.fromX, facingLeft: true, frame: Int(into / 0.5) % 2)
        case .drink:
            return State(kind: .drink, x: s.fromX, facingLeft: false, frame: Int(into / 0.4) % 2)
        case .lookAround:
            return State(kind: .lookAround, x: s.fromX, facingLeft: s.toX >= 0.5, frame: 0)
        default:
            return State(kind: s.kind, x: s.fromX, facingLeft: s.toX < 0.5, frame: Int(into / 0.75) % 2)
        }
    }

    /// Plans a whole day, from waking up to walking back to bed.
    static func plan(day: Int, changes: [Int]) -> [Segment] {
        var random = SplitMix(seed: UInt64(bitPattern: Int64(day)) &* 0x9E37_79B9_7F4A_7C15 &+ 17)
        var plan: [Segment] = []
        var t = wakeUp
        var x = sleepSpot
        var facingLeft = false
        var lastMeal: TimeInterval = -.infinity
        var lastDrink: TimeInterval = -.infinity
        var lastZoomies: TimeInterval = -.infinity

        func add(_ kind: Kind, _ duration: TimeInterval, to: Double? = nil) {
            let toX = to ?? x
            // For still kinds, toX < 0.5 means facing left; keep the way the cat last faced.
            let facing: Double = kind == .walk || kind == .zoomies ? toX : (facingLeft ? 0 : 1)
            plan.append(Segment(kind: kind, start: t, duration: duration, fromX: x, toX: facing))
            if kind == .walk { facingLeft = toX < x; x = toX }
            if kind == .eat { facingLeft = true }
            if kind == .drink { facingLeft = false }
            t += duration
        }
        func walkTime(_ a: Double, _ b: Double) -> TimeInterval { abs(b - a) * walkAcross }
        func walk(to target: Double) { if abs(target - x) > 0.001 { add(.walk, max(0.8, walkTime(x, target)), to: target) } }

        add(.stretch, 4)
        let blockEnds = changes.filter { $0 >= 6 && $0 < 23 }.sorted().map { TimeInterval($0) * 3_600 } + [bedtime]
        for end in blockEnds {
            let leaveTo = end == bedtime ? sleepSpot : 0.0
            while true {
                // Pick something to do next, as a list of steps, and see if it fits before we have to go.
                var steps: [(Kind, TimeInterval, Double?)] = []
                let roll = random.next(100)
                let hour = t / 3_600
                let hungry = t - lastMeal > 3 * 3_600 || (hour < 8 && lastMeal < 0)
                if hungry && roll < 45 {
                    steps = [(.walk, 0, foodSpot), (.eat, random.between(40, 80), nil)]
                } else if t - lastDrink > 5_400 && roll < 30 {
                    steps = [(.walk, 0, waterSpot), (.drink, random.between(20, 40), nil)]
                } else {
                    let evening = hour >= 19
                    let weights: [(Kind, Int)] = [(.sit, 3), (.lookAround, 2), (.walk, 4), (.loaf, evening ? 5 : 3),
                                                  (.nap, evening ? 3 : 2), (.play, evening ? 1 : 2),
                                                  (.zoomies, t - lastZoomies > 7_200 ? 1 : 0), (.stretch, 1)]
                    switch random.pick(weights) {
                    case .sit: steps = [(.sit, random.between(40, 150), nil)]
                    case .lookAround: steps = [(.lookAround, random.between(15, 40), nil)]
                    case .loaf: steps = [(.loaf, random.between(180, 600), nil)]
                    case .nap: steps = [(.nap, random.between(1_200, 3_600), nil), (.stretch, 4, nil)]
                    case .play: steps = [(.play, (random.between(40, 100) / playPeriod).rounded() * playPeriod, nil)]
                    case .zoomies: steps = [(.zoomies, runAcross * 2 * (x < 0.5 ? 1 - x : x) + 0.4, nil)]
                    case .stretch: steps = [(.stretch, 4, nil)]
                    default:
                        var to = spots[random.next(spots.count)]
                        if abs(to - x) < 0.1 { to = spots[((spots.firstIndex(of: to) ?? 0) + 2) % spots.count] }
                        steps = [(.walk, 0, to)]
                    }
                }
                // How long it takes, including walking there and, after, walking to where we must be by `end`.
                var at = x
                var needed: TimeInterval = 0
                for (kind, duration, to) in steps {
                    if kind == .walk, let to { needed += max(0.8, walkTime(at, to)); at = to } else { needed += duration }
                }
                needed += max(0.8, walkTime(at, leaveTo))
                if t + needed > end - 1 { break }
                for (kind, duration, to) in steps {
                    if kind == .walk, let to { walk(to: to) } else { add(kind, duration) }
                    if kind == .eat { lastMeal = t }
                    if kind == .drink { lastDrink = t }
                    if kind == .zoomies { lastZoomies = t }
                }
            }
            // Sit until it's time, then walk to the door (left edge) or, at bedtime, to bed.
            let travel = abs(leaveTo - x) > 0.001 ? max(0.8, walkTime(x, leaveTo)) : 0
            let wait = end - t - travel
            if wait > 0 { add(.sit, wait) }
            walk(to: leaveTo)
            t = end
        }
        return plan
    }

    // MARK: - Helpers

    /// A small, fast, repeatable random number generator, so each day's plan is the same on every screen.
    struct SplitMix {
        var state: UInt64
        init(seed: UInt64) { state = seed }
        mutating func nextRaw() -> UInt64 {
            state &+= 0x9E37_79B9_7F4A_7C15
            var z = state
            z = (z ^ (z >> 30)) &* 0xBF58_476D_1CE4_E5B9
            z = (z ^ (z >> 27)) &* 0x94D0_49BB_1331_11EB
            return z ^ (z >> 31)
        }
        mutating func next(_ n: Int) -> Int { Int(nextRaw() % UInt64(max(1, n))) }
        mutating func between(_ a: TimeInterval, _ b: TimeInterval) -> TimeInterval {
            a + (b - a) * Double(nextRaw() % 10_000) / 10_000
        }
        mutating func pick(_ weights: [(Kind, Int)]) -> Kind {
            let total = weights.reduce(0) { $0 + $1.1 }
            var roll = next(total)
            for (kind, weight) in weights {
                if roll < weight { return kind }
                roll -= weight
            }
            return .sit
        }
    }

    /// Plans are worked out once a day (per set of room changes) and kept.
    final class PlanCache: @unchecked Sendable {
        private let lock = NSLock()
        private var stored: [String: [Segment]] = [:]

        func plan(day: Int, changes: [Int]) -> [Segment] {
            let k = "\(day)|\(changes)"
            lock.lock(); defer { lock.unlock() }
            if let plan = stored[k] { return plan }
            if stored.count > 8 { stored = [:] }
            let plan = IdleBehaviour.plan(day: day, changes: changes)
            stored[k] = plan
            return plan
        }
    }

    static let cache = PlanCache()
}
