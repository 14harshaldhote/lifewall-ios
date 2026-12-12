import Foundation
import HealthKit

/// Steps and workout streak. Health data is locked while the phone is locked → returns nil, caller uses cache.
enum HealthData {
    static let store = HKHealthStore()

    static func authorize() async {
        guard HKHealthStore.isHealthDataAvailable() else { return }
        let read: Set<HKObjectType> = [HKQuantityType(.stepCount), HKObjectType.workoutType()]
        try? await store.requestAuthorization(toShare: [], read: read)
    }

    static func stepsToday() async -> Int? {
        guard HKHealthStore.isHealthDataAvailable() else { return nil }
        let start = Calendar.current.startOfDay(for: .now)
        let query = HKStatisticsQueryDescriptor(
            predicate: .quantitySample(
                type: HKQuantityType(.stepCount),
                predicate: HKQuery.predicateForSamples(withStart: start, end: .now)
            ),
            options: .cumulativeSum
        )
        do {
            let stats = try await query.result(for: store)
            return Int(stats?.sumQuantity()?.doubleValue(for: .count()) ?? 0)
        } catch {
            return nil
        }
    }

    /// Consecutive days with a workout of 20+ minutes. Today not done yet does not break the streak.
    static func workouts() async -> (streak: Int, today: Bool)? {
        guard HKHealthStore.isHealthDataAvailable() else { return nil }
        let cal = Calendar.current
        let today = cal.startOfDay(for: .now)
        guard let from = cal.date(byAdding: .day, value: -60, to: today) else { return nil }
        let query = HKSampleQueryDescriptor(
            predicates: [.workout(HKQuery.predicateForSamples(withStart: from, end: .now))],
            sortDescriptors: []
        )
        guard let list = try? await query.result(for: store) else { return nil }
        let days = Set(list.filter { $0.duration >= 20 * 60 }.map { cal.startOfDay(for: $0.startDate) })
        return (Streak.count(days: days, today: today, calendar: cal), days.contains(today))
    }
}

/// Pure streak counter (unit-tested).
enum Streak {
    static func count(days: Set<Date>, today: Date, calendar: Calendar) -> Int {
        var day = today
        if !days.contains(day) {
            guard let yesterday = calendar.date(byAdding: .day, value: -1, to: day) else { return 0 }
            day = yesterday
        }
        var streak = 0
        while days.contains(day) {
            streak += 1
            guard let prev = calendar.date(byAdding: .day, value: -1, to: day) else { break }
            day = prev
        }
        return streak
    }
}
