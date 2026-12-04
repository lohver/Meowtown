import Foundation

/// Writes a few lines of the diary in the cat's voice from what happened that day.
public enum DiaryWriter {
    public struct Day: Sendable {
        public var steps: Int
        public var goal: Int
        public var finds: [FindKind]
        public var visitors: [String]
        public var weekdaySeed: Int

        public init(steps: Int, goal: Int, finds: [FindKind], visitors: [String] = [], weekdaySeed: Int = 0) {
            self.steps = steps
            self.goal = goal
            self.finds = finds
            self.visitors = visitors
            self.weekdaySeed = weekdaySeed
        }
    }

    public static func lines(for day: Day) -> [String] {
        var lines: [String] = []
        if day.steps == 0 {
            return [pick(["A quiet day. I napped in the sunbeam and dreamed about fish.",
                          "Stayed in and watched the window. Nothing wrong with that."], day.weekdaySeed)]
        }
        if let first = day.finds.first {
            lines.append(pick(["Went exploring and found \(article(first)) by the pond.",
                               "Went out early and came back with \(article(first)).",
                               "Sniffed around the bushes and found \(article(first))."], day.weekdaySeed))
        } else {
            lines.append(pick(["Went for a little wander. Nothing to bring home yet.",
                               "A short stroll today. Tomorrow I'll find something."], day.weekdaySeed))
        }
        if day.finds.count > 1 {
            let rest = day.finds.dropFirst().map { $0.displayName.lowercased() }
            lines.append("Also found \(rest.joined(separator: " and ")). Best day.")
        }
        for visitor in day.visitors.prefix(2) {
            lines.append(pick(["\(visitor) came over and fell asleep in MY bed. Typical.",
                               "\(visitor) visited. We shared the rug."], day.weekdaySeed + visitor.count))
        }
        if day.steps >= day.goal && day.goal > 0 {
            lines.append(pick(["We reached our goal together.", "Goal reached. I'm very proud of us."], day.weekdaySeed))
        }
        return lines
    }

    private static func article(_ kind: FindKind) -> String {
        let name = kind.displayName.lowercased()
        return "aeiou".contains(name.first ?? "x") ? "an \(name)" : "a \(name)"
    }

    private static func pick(_ options: [String], _ seed: Int) -> String {
        options[abs(seed) % options.count]
    }
}
