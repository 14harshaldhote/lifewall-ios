import ActivityKit
import WidgetKit
import SwiftUI

private let red = Color(red: 0.886, green: 0.294, blue: 0.290)

/// Lock screen timer card. iOS ticks the timer and fills the bar itself (no app wake-ups).
struct FocusTimerLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusTimerAttributes.self) { context in
            LockScreenCard(state: context.state)
                .activityBackgroundTint(Color(white: 0.1))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: context.state.symbol).foregroundStyle(red)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    TimerText(state: context.state).font(.title3.monospacedDigit())
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ProgressView(timerInterval: context.state.start...context.state.end, countsDown: false) {
                        EmptyView()
                    } currentValueLabel: {
                        EmptyView()
                    }
                    .tint(red)
                }
            } compactLeading: {
                Image(systemName: context.state.symbol).foregroundStyle(red)
            } compactTrailing: {
                TimerText(state: context.state).monospacedDigit().frame(maxWidth: 56)
            } minimal: {
                Image(systemName: context.state.symbol).foregroundStyle(red)
            }
        }
    }
}

private struct LockScreenCard: View {
    let state: FocusTimerAttributes.ContentState

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Label(state.title, systemImage: state.ronin ? "figure.mind.and.body" : state.symbol)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                TimerText(state: state)
                    .font(.title2.weight(.semibold).monospacedDigit())
                    .foregroundStyle(.white)
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 130, alignment: .trailing)
            }
            ProgressView(timerInterval: state.start...state.end, countsDown: false) {
                EmptyView()
            } currentValueLabel: {
                EmptyView()
            }
            .tint(red)
        }
        .padding(14)
    }
}

/// Elapsed time for deep work, time left for the sleep window.
private struct TimerText: View {
    let state: FocusTimerAttributes.ContentState

    var body: some View {
        if state.countsDown {
            Text(timerInterval: Date.now...max(Date.now, state.end), countsDown: true)
        } else {
            Text(timerInterval: state.start...state.start.addingTimeInterval(12 * 3600), countsDown: false)
        }
    }
}
