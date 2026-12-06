import Foundation
import HealthKit

/// Steps for one day, split so running can count double towards finds.
/// Today's movement. Wheelchair pushes count like steps everywhere, so nobody is left out of finds.
struct DaySteps: Equatable, Sendable {
    var walking: Int
    var running: Int
    var pushes: Int = 0
    var metres: Int = 0
    var total: Int { walking + running + pushes }
}

enum StepSourceError: LocalizedError, Equatable {
    case unavailable
    case failed(String)

    var errorDescription: String? {
        switch self {
        case .unavailable:
            return String(localized: "Step counting isn't available on this device.")
        case .failed:
            return String(localized: "We couldn't read your steps just now. Please try again in a moment.")
        }
    }
}

/// Where steps come from. The real app uses HealthKit; previews, tests and the simulator use a demo source.
@MainActor
protocol StepSource: AnyObject {
    /// True once we've asked. Apple never tells apps whether reading was allowed.
    var hasRequestedAccess: Bool { get }
    func requestAccess() async throws
    func steps(on day: Date) async throws -> DaySteps
    /// Daily totals for the `days` days before today, oldest first.
    func dailyTotals(lastDays days: Int) async throws -> [Int]
    /// Calls `onChange` when new steps arrive, including in the background where the system allows.
    func startObserving(onChange: @escaping @MainActor () -> Void)
    /// Steps between two times today, for walks like a morning walk before 9am.
    func stepCount(from start: Date, to end: Date) async throws -> Int
}

extension StepSource {
    func stepCount(from start: Date, to end: Date) async throws -> Int { 0 }
}

/// Reads steps from Apple Health. Read only; nothing is written back.
@MainActor
final class HealthKitStepSource: StepSource {
    private let store = HKHealthStore()
    private let stepType = HKQuantityType(.stepCount)
    private let runningSpeed = HKQuantityType(.runningSpeed)
    private let pushType = HKQuantityType(.pushCount)
    private let distanceType = HKQuantityType(.distanceWalkingRunning)
    private let wheelchairDistance = HKQuantityType(.distanceWheelchair)
    private var observer: HKObserverQuery?
    private let requestedKey = "health.requestedAccess"

    var hasRequestedAccess: Bool { UserDefaults.standard.bool(forKey: requestedKey) }

    static var isAvailable: Bool { HKHealthStore.isHealthDataAvailable() }

    func requestAccess() async throws {
        guard Self.isAvailable else { throw StepSourceError.unavailable }
        do {
            try await store.requestAuthorization(toShare: [], read: [stepType, runningSpeed, pushType, distanceType, wheelchairDistance])
            UserDefaults.standard.set(true, forKey: requestedKey)
        } catch {
            Log.health.error("Authorisation failed: \(error.localizedDescription, privacy: .public)")
            throw StepSourceError.failed(error.localizedDescription)
        }
    }

    func steps(on day: Date) async throws -> DaySteps {
        guard Self.isAvailable else { throw StepSourceError.unavailable }
        let start = Calendar.current.startOfDay(for: day)
        guard let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { return DaySteps(walking: 0, running: 0) }
        let total = try await sum(from: start, to: end)
        let running = try await runningSteps(from: start, to: end)
        let run = min(running, total)
        let pushes = try await sum(pushType, unit: .count(), from: start, to: end)
        let metres = try await sum(distanceType, unit: .meter(), from: start, to: end)
            + sum(wheelchairDistance, unit: .meter(), from: start, to: end)
        return DaySteps(walking: total - run, running: run, pushes: pushes, metres: metres)
    }

    func dailyTotals(lastDays days: Int) async throws -> [Int] {
        guard Self.isAvailable, days > 0 else { return [] }
        let today = Calendar.current.startOfDay(for: Date())
        var totals: [Int] = []
        for offset in stride(from: days, through: 1, by: -1) {
            guard let start = Calendar.current.date(byAdding: .day, value: -offset, to: today),
                  let end = Calendar.current.date(byAdding: .day, value: 1, to: start) else { continue }
            totals.append(try await sum(from: start, to: end))
        }
        return totals
    }

    func startObserving(onChange: @escaping @MainActor () -> Void) {
        guard Self.isAvailable, observer == nil else { return }
        let query = HKObserverQuery(sampleType: stepType, predicate: nil) { _, completion, error in
            if let error {
                Log.health.error("Observer error: \(error.localizedDescription, privacy: .public)")
            } else {
                Task { @MainActor in onChange() }
            }
            completion()
        }
        observer = query
        store.execute(query)
        store.enableBackgroundDelivery(for: stepType, frequency: .immediate) { success, error in
            if let error {
                Log.health.error("Background delivery failed: \(error.localizedDescription, privacy: .public)")
            } else if !success {
                Log.health.notice("Background delivery not enabled")
            }
        }
    }

    // MARK: - Queries

    func stepCount(from start: Date, to end: Date) async throws -> Int {
        guard Self.isAvailable, end > start else { return 0 }
        return try await sum(from: start, to: end)
    }

    private func sum(from start: Date, to end: Date) async throws -> Int {
        try await sum(stepType, unit: .count(), from: start, to: end)
    }

    private func sum(_ type: HKQuantityType, unit: HKUnit, from start: Date, to end: Date) async throws -> Int {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let descriptor = HKStatisticsQueryDescriptor(
            predicate: HKSamplePredicate.quantitySample(type: type, predicate: predicate),
            options: .cumulativeSum)
        do {
            let result = try await descriptor.result(for: store)
            return Int(result?.sumQuantity()?.doubleValue(for: unit) ?? 0)
        } catch {
            if (error as? HKError)?.code == .errorNoData { return 0 }
            Log.health.error("Step sum failed: \(error.localizedDescription, privacy: .public)")
            throw StepSourceError.failed(error.localizedDescription)
        }
    }

    /// Steps taken while running: step samples that overlap running speed samples.
    /// A good-enough estimate; refined on device testing.
    private func runningSteps(from start: Date, to end: Date) async throws -> Int {
        let predicate = HKQuery.predicateForSamples(withStart: start, end: end, options: .strictStartDate)
        let speedDescriptor = HKSampleQueryDescriptor(
            predicates: [HKSamplePredicate.quantitySample(type: runningSpeed, predicate: predicate)],
            sortDescriptors: [])
        let stepDescriptor = HKSampleQueryDescriptor(
            predicates: [HKSamplePredicate.quantitySample(type: stepType, predicate: predicate)],
            sortDescriptors: [])
        do {
            let speeds = try await speedDescriptor.result(for: store)
            guard !speeds.isEmpty else { return 0 }
            let steps = try await stepDescriptor.result(for: store)
            var running = 0.0
            for sample in steps {
                let overlaps = speeds.contains { $0.startDate < sample.endDate && $0.endDate > sample.startDate }
                if overlaps { running += sample.quantity.doubleValue(for: .count()) }
            }
            return Int(running)
        } catch {
            // Running data is optional; never fail the whole read because of it.
            Log.health.notice("Running steps unavailable: \(error.localizedDescription, privacy: .public)")
            return 0
        }
    }
}

/// A pretend step source for previews, tests, the simulator and App Store screenshots.
@MainActor
final class DemoStepSource: StepSource {
    var today: DaySteps
    var history: [Int]
    /// Steps before 9am today, for the morning-walk cat. `-morningSteps N` sets it in demos.
    var morningSteps = 0
    private(set) var hasRequestedAccess = false
    private var onChange: (@MainActor () -> Void)?

    init(today: DaySteps = DaySteps(walking: 5_180, running: 0),
         history: [Int] = [8_200, 7_400, 9_100, 4_300, 7_240, 11_800, 6_400, 7_100, 6_900, 5_500, 8_800, 7_300, 6_100, 7_700]) {
        self.today = today
        self.history = history
    }

    func requestAccess() async throws { hasRequestedAccess = true }
    func stepCount(from start: Date, to end: Date) async throws -> Int { morningSteps }
    func steps(on day: Date) async throws -> DaySteps {
        Calendar.current.isDateInToday(day) ? today : DaySteps(walking: history.last ?? 0, running: 0)
    }
    func dailyTotals(lastDays days: Int) async throws -> [Int] { Array(history.suffix(days)) }
    func startObserving(onChange: @escaping @MainActor () -> Void) { self.onChange = onChange }

    /// Simulate walking, for previews and tests.
    func walk(_ steps: Int, running: Int = 0) {
        today.walking += steps
        today.running += running
        onChange?()
    }
}
