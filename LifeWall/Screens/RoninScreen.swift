import SwiftUI
import UIKit

/// Full-screen animated Ronin. Opens when Ronin mode is triggered.
struct RoninScreen: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = Store.shared
    @State private var snapshot = Snapshot()

    private var mode: Mode { snapshot.mode }
    private var background: Color { Theme.flat(mode) }

    var body: some View {
        ZStack {
            background.ignoresSafeArea()
            VStack(spacing: 18) {
                Text("RONIN · " + mode.label.uppercased())
                    .font(.system(size: 13, weight: .heavy))
                    .kerning(2)
                    .foregroundStyle(Theme.softRed)
                Text(RoninLines.motto(for: mode))
                    .font(.system(size: 28, weight: .semibold, design: .serif))
                    .multilineTextAlignment(.center)
                RoninFigure(pose: RoninLines.pose(for: mode), background: background, speed: speed)
                    .frame(height: 300)
                focusLine
                Spacer(minLength: 0)
                HStack(spacing: 12) {
                    Button("End Ronin") {
                        Ronin.set(false)
                        Task { _ = await Engine.refresh() }
                        dismiss()
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(Theme.red)
                    Button("Hide") { dismiss() }
                        .buttonStyle(.bordered)
                        .tint(.white)
                }
            }
            .foregroundStyle(.white)
            .padding(24)
        }
        .onAppear { UIApplication.shared.isIdleTimerDisabled = true }
        .onDisappear { UIApplication.shared.isIdleTimerDisabled = false }
        .task { snapshot = await Engine.refresh() }
    }

    /// Slower motion at night and when the battery is low.
    private var speed: Double {
        switch mode {
        case .sleep: return 0.5
        case .lowBattery: return 0.35
        default: return 1
        }
    }

    @ViewBuilder private var focusLine: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(spacing: 8) {
                if let start = store.state.focusStart {
                    Text(elapsed(context.date.timeIntervalSince(start)))
                        .font(.system(size: 40, weight: .light, design: .rounded))
                        .monospacedDigit()
                }
                Text(oneThing)
                    .font(.body.weight(.medium))
                    .multilineTextAlignment(.center)
                    .opacity(0.85)
            }
        }
    }

    private var oneThing: String {
        switch mode {
        case .morning: return snapshot.workedOutToday ? "Workout done · \(snapshot.streak)-day streak" : store.settings.workout
        case .work, .auto: return snapshot.reminders.first ?? "Choose one task and finish it"
        case .study: return "\(snapshot.cardQ)\n\(snapshot.cardA)"
        case .sleep:
            let wake = ModeRules.nextWake(after: .now, wakeMin: store.settings.wakeMin)
            return "\(Fmt.dur(wake.timeIntervalSinceNow)) till \(Fmt.hm(wake))"
        case .travel, .offline:
            guard let base = store.state.base, let here = snapshot.here else { return "Pin your base to find the way back" }
            return "\(base.name): \(Geo.distanceText(Geo.km(here, base))) \(Geo.compass(Geo.bearing(here, base)))"
        case .lowBattery: return "\(snapshot.battery)% · \(store.settings.ifFound)"
        case .pack: return store.settings.packing.replacingOccurrences(of: "\n", with: " · ")
        }
    }

    private func elapsed(_ seconds: TimeInterval) -> String {
        let s = max(0, Int(seconds))
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
}
