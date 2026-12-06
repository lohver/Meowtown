import Foundation

/// What your cat gets up to while you watch the room (Alvin: more varied, so Cosy mode is worth watching).
/// The day is cut into short moments. Each moment picks a behaviour from the time alone, so every screen showing the
/// room agrees, nothing is stored, and the cat's spot carries on from one moment to the next.
public enum IdleBehaviour {
    public enum Kind: Equatable, Sendable {
        /// Sitting, blinking now and then.
        case sit
        /// Sitting and looking the other way.
        case lookAround
        /// Trotting across the floor to a new spot.
        case walk
        /// Lying down, eyes open, tail flicking.
        case loaf
        /// Curled up asleep.
        case nap
        /// A big stretch, front paws out.
        case stretch
    }

    public struct State: Equatable, Sendable {
        public var kind: Kind
        /// Where the cat is across the floor, from 0 (left spot) to 1 (right spot).
        public var x: Double
        public var facingLeft: Bool
        /// 0 or 1, for the walking legs and the tail flick.
        public var frame: Int
    }

    /// How long each moment lasts.
    public static let moment: TimeInterval = 14
    /// How long a walk across the floor takes; the cat sits for the rest of that moment.
    public static let walkTime: TimeInterval = 4
    static let spots: [Double] = [0.0, 0.3, 0.55, 0.8, 1.0]

    /// The weighted choices for a moment: mostly sitting and wandering, with a nap or a loaf now and then.
    static let choices: [(Kind, Int)] = [(.sit, 3), (.walk, 4), (.loaf, 2), (.nap, 1), (.lookAround, 2), (.stretch, 1)]

    public static func state(at time: TimeInterval) -> State {
        let n = Int((time / moment).rounded(.down))
        let into = time - Double(n) * moment
        let kind = kind(of: n)
        let here = spot(after: n - 1)
        switch kind {
        case .walk:
            let to = spot(after: n)
            // Already there: look around instead of walking on the spot.
            if to == here { return State(kind: .sit, x: here, facingLeft: !facing(after: n - 1), frame: 0) }
            let progress = min(1, into / walkTime)
            let x = here + (to - here) * progress
            return State(kind: progress < 1 ? .walk : .sit, x: x, facingLeft: to < here,
                         frame: Int(into / 0.25) % 2)
        case .lookAround:
            return State(kind: .sit, x: here, facingLeft: !facing(after: n - 1), frame: 0)
        case .stretch:
            // Stretch for the first two seconds, then sit.
            return State(kind: into < 2 ? .stretch : .sit, x: here, facingLeft: facing(after: n - 1), frame: 0)
        default:
            return State(kind: kind, x: here, facingLeft: facing(after: n - 1), frame: Int(into / 0.75) % 2)
        }
    }

    static func kind(of n: Int) -> Kind {
        let total = choices.reduce(0) { $0 + $1.1 }
        var roll = hash(n) % total
        for (kind, weight) in choices {
            if roll < weight { return kind }
            roll -= weight
        }
        return .sit
    }

    /// The spot the cat is on at the end of moment `n`: where the last walk went.
    static func spot(after n: Int) -> Double {
        var k = n
        for _ in 0..<60 {
            if kind(of: k) == .walk { return spots[hash(k &* 7 &+ 3) % spots.count] }
            k -= 1
        }
        return spots[2]
    }

    /// Which way the cat faces after moment `n`: the way it last walked.
    static func facing(after n: Int) -> Bool {
        var k = n
        for _ in 0..<60 {
            if kind(of: k) == .walk {
                let from = spot(after: k - 1), to = spot(after: k)
                if from != to { return to < from }
            }
            k -= 1
        }
        return false
    }

    static func hash(_ n: Int) -> Int {
        var x = UInt64(bitPattern: Int64(n)) &+ 0x9E37_79B9_7F4A_7C15
        x = (x ^ (x >> 30)) &* 0xBF58_476D_1CE4_E5B9
        x = (x ^ (x >> 27)) &* 0x94D0_49BB_1331_11EB
        x ^= x >> 31
        return Int(x % 1_000_003)
    }
}
