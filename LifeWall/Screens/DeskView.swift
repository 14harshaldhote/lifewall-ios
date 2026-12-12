import SwiftUI
import UIKit
import CoreMotion

/// Fake always-on display + Flip-to-Focus (phone face-down = focus starts, pick up = session saved).
@MainActor
final class DeskModel: ObservableObject {
    @Published var snapshot = Snapshot()
    @Published var awake = true
    @Published var lastSession: TimeInterval?

    private let motion = CMMotionManager()
    private var timer: Timer?
    private var lastWake = Date.now
    private var downSince: Date?
    private var faceDown = false
    private var savedBrightness: CGFloat = 0.5
    private var ticks = 0

    func start() {
        UIApplication.shared.isIdleTimerDisabled = true        // never auto-lock
        UIDevice.current.isProximityMonitoringEnabled = true   // face-down / pocket → screen off
        savedBrightness = UIScreen.main.brightness
        wake()
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 0.2             // gyro + accelerometer fused
            motion.startDeviceMotionUpdates(to: .main) { [weak self] data, _ in
                guard let data else { return }
                self?.handle(data)
            }
        }
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            Task { @MainActor in self?.tick() }
        }
        Task { await refresh() }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
        motion.stopDeviceMotionUpdates()
        UIApplication.shared.isIdleTimerDisabled = false
        UIDevice.current.isProximityMonitoringEnabled = false
        UIScreen.main.brightness = savedBrightness
    }

    func wake() {
        lastWake = .now
        awake = true
        UIScreen.main.brightness = 0.6
    }

    private func handle(_ m: CMDeviceMotion) {
        let a = m.userAcceleration
        if sqrt(a.x * a.x + a.y * a.y + a.z * a.z) > 0.08 { wake() }   // picked up or bumped
        let store = Store.shared
        if m.gravity.z > 0.9 {                                          // screen facing the desk
            if downSince == nil { downSince = .now }
            if !faceDown, let since = downSince, Date.now.timeIntervalSince(since) > 3 {
                faceDown = true
                store.state.startFocus(at: since)
                Task { await LiveTimer.sync(mode: snapshot.mode) }
            }
        } else {
            downSince = nil
            if faceDown {
                faceDown = false
                lastSession = store.state.focusStart.map { Date.now.timeIntervalSince($0) }
                if !store.state.ronin { store.state.endFocus() }
                Task { await refresh() }
            }
        }
    }

    private func tick() {
        if awake, Date.now.timeIntervalSince(lastWake) > 15 {
            awake = false
            let hour = Calendar.current.component(.hour, from: .now)
            UIScreen.main.brightness = (hour >= 22 || hour < 5) ? 0 : 0.12
        }
        ticks += 1
        if ticks % 24 == 0 { Task { await refresh() } }   // every 2 minutes
    }

    private func refresh() async {
        snapshot = await Engine.refresh()
    }
}

struct DeskView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var store = Store.shared
    @StateObject private var model = DeskModel()

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 14) {
                if store.state.ronin {
                    RoninFigure(pose: RoninLines.pose(for: model.snapshot.mode), background: .black,
                                speed: model.snapshot.mode == .sleep ? 0.5 : 1)
                        .frame(height: 150)
                }
                clock
                info
                Text("Face-down = focus · double-tap = exit")
                    .font(.caption)
                    .opacity(0.45)
            }
            .foregroundStyle(.white.opacity(model.awake ? 0.95 : 0.45))
        }
        .contentShape(Rectangle())
        .onTapGesture(count: 2) { dismiss() }
        .onTapGesture { model.wake() }
        .onAppear { model.start() }
        .onDisappear { model.stop() }
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
    }

    /// Clock inside a seconds ring that sweeps once a minute.
    private var clock: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            let second = Double(Calendar.current.component(.second, from: context.date))
            ZStack {
                Circle().stroke(Color.white.opacity(0.15), lineWidth: 3)
                Circle()
                    .trim(from: 0, to: second / 60)
                    .stroke(Theme.red, style: StrokeStyle(lineWidth: 3, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                VStack(spacing: 2) {
                    Text(context.date.formatted(date: .omitted, time: .shortened))
                        .font(.system(size: 46, weight: .thin, design: .rounded))
                        .monospacedDigit()
                    Text(context.date.formatted(.dateTime.weekday(.wide).day().month(.wide)))
                        .font(.footnote)
                        .foregroundStyle(Theme.softRed)
                }
            }
            .frame(width: 210, height: 210)
        }
    }

    private var info: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            VStack(alignment: .leading, spacing: 10) {
                if let start = store.state.focusStart {
                    HStack(spacing: 8) {
                        BreathingDot()
                        Text((store.state.ronin ? "Ronin focus " : "Deep work ") + elapsed(since: start, now: context.date))
                            .monospacedDigit()
                    }
                } else if let last = model.lastSession {
                    Label("Last session \(Fmt.dur(last)) · today " + String(format: "%.1fh", model.snapshot.focusToday),
                          systemImage: "checkmark.circle")
                }
                if let task = model.snapshot.reminders.first { Label(task, systemImage: "checklist") }
                if model.snapshot.mode == .study || model.snapshot.mode == .sleep {
                    let wake = ModeRules.nextWake(after: context.date, wakeMin: store.settings.wakeMin)
                    Label("Sleep left " + Fmt.dur(wake.timeIntervalSince(context.date)), systemImage: "moon.zzz")
                }
                Label("\(model.snapshot.battery)%" + (model.snapshot.charging ? " charging" : ""),
                      systemImage: model.snapshot.charging ? "battery.100.bolt" : "battery.75")
                if let steps = model.snapshot.steps { Label("\(steps) steps", systemImage: "figure.walk") }
            }
            .font(.title3)
        }
    }

    private func elapsed(since start: Date, now: Date) -> String {
        let s = max(0, Int(now.timeIntervalSince(start)))
        return String(format: "%d:%02d:%02d", s / 3600, (s % 3600) / 60, s % 60)
    }
}

/// Red dot that slowly fades in and out while focus runs.
struct BreathingDot: View {
    @State private var on = false

    var body: some View {
        Circle()
            .fill(Theme.red)
            .frame(width: 10, height: 10)
            .opacity(on ? 1 : 0.25)
            .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: on)
            .onAppear { on = true }
    }
}
