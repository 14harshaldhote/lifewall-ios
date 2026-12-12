import Foundation
import ActivityKit

/// Starts, updates and ends the lock screen timer card (Live Activity).
/// Deep work (count-up) wins over the sleep window (count-down).
@MainActor
enum LiveTimer {
    static func desiredState(mode: Mode, now: Date) -> FocusTimerAttributes.ContentState? {
        let store = Store.shared
        let ronin = store.state.ronin
        if let start = store.state.focusStart {
            return .init(title: ronin ? "Ronin focus" : "Deep work", symbol: "hourglass",
                         start: start, end: start.addingTimeInterval(90 * 60), countsDown: false, ronin: ronin)
        }
        if mode == .study || mode == .sleep {
            let cfg = store.settings
            let wake = ModeRules.nextWake(after: now, wakeMin: cfg.wakeMin)
            let windowStart = wake.addingTimeInterval(-Double(minutesBetween(cfg.studyMin, cfg.wakeMin)) * 60)
            return .init(title: "Sleep window", symbol: "moon.zzz", start: min(windowStart, now),
                         end: wake, countsDown: true, ronin: ronin)
        }
        return nil
    }

    /// Minutes from a to b going forward (crossing midnight).
    nonisolated static func minutesBetween(_ a: Int, _ b: Int) -> Int {
        ((b - a) % 1440 + 1440) % 1440
    }

    static func sync(mode: Mode, now: Date = .now) async {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let running = Activity<FocusTimerAttributes>.activities
        guard let state = desiredState(mode: mode, now: now) else {
            for activity in running { await activity.end(nil, dismissalPolicy: .immediate) }
            return
        }
        let content = ActivityContent(state: state, staleDate: nil)
        if let first = running.first {
            await first.update(content)
            for extra in running.dropFirst() { await extra.end(nil, dismissalPolicy: .immediate) }
        } else {
            _ = try? Activity.request(attributes: FocusTimerAttributes(name: "LifeWall"),
                                      content: content, pushType: nil)
        }
    }
}
