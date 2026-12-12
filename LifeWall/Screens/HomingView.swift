import SwiftUI
import CoreMotion
import CoreLocation

/// 3D Homing: GPS distance + gyro/compass arrow + barometer floors back to your base pin.
@MainActor
final class HomingModel: ObservableObject {
    @Published var heading = 0.0
    @Published var floors: Int?

    private let motion = CMMotionManager()
    private let altimeter = CMAltimeter()

    func start() {
        Locator.shared.startLive()
        let frames = CMMotionManager.availableAttitudeReferenceFrames()
        let frame: CMAttitudeReferenceFrame = frames.contains(.xTrueNorthZVertical) ? .xTrueNorthZVertical : .xMagneticNorthZVertical
        if motion.isDeviceMotionAvailable {
            motion.deviceMotionUpdateInterval = 1.0 / 30
            motion.startDeviceMotionUpdates(using: frame, to: .main) { [weak self] data, _ in
                if let heading = data?.heading { self?.heading = heading }
            }
        }
        // Floors are only trusted for 4 h after pinning (weather shifts pressure ~1 hPa ≈ 3 floors).
        if let base = Store.shared.state.base, let ref = base.hPa, let saved = base.t,
           Date.now.timeIntervalSince(saved) < 4 * 3600, CMAltimeter.isRelativeAltitudeAvailable() {
            altimeter.startRelativeAltitudeUpdates(to: .main) { [weak self] data, _ in
                if let kPa = data?.pressure.doubleValue {
                    self?.floors = Geo.floors(pressure: kPa * 10, reference: ref)
                }
            }
        }
    }

    func stop() {
        Locator.shared.stopLive()
        motion.stopDeviceMotionUpdates()
        altimeter.stopRelativeAltitudeUpdates()
    }
}

struct HomingView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var locator = Locator.shared
    @StateObject private var model = HomingModel()
    private let base = Store.shared.state.base

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            VStack(spacing: 22) {
                if let base, let here = currentPin {
                    Text(base.name).font(.title2.bold())
                    ZStack {
                        PulseRings()
                        Image(systemName: "location.north.fill")
                            .font(.system(size: 120))
                            .foregroundStyle(Theme.red)
                            .rotationEffect(.degrees(Geo.bearing(here, base) - model.heading))
                            .animation(.easeOut(duration: 0.2), value: model.heading)
                    }
                    .frame(width: 240, height: 240)
                    Text(Geo.distanceText(Geo.km(here, base)))
                        .font(.system(size: 44, weight: .bold, design: .rounded))
                        .monospacedDigit()
                    if let f = model.floors, f != 0 {
                        Label(Fmt.floorsText(f), systemImage: f > 0 ? "arrow.down" : "arrow.up")
                            .font(.title2)
                            .foregroundStyle(Theme.softRed)
                    }
                    if let accuracy = locator.live?.horizontalAccuracy, accuracy > 30 {
                        Text("GPS ±\(Int(accuracy)) m: move to open sky").font(.footnote).opacity(0.6)
                    }
                } else {
                    Text(base == nil ? "No base pinned yet" : "Getting GPS…").font(.title3)
                }
                Button("Close") { dismiss() }
                    .buttonStyle(.bordered)
                    .tint(Theme.red)
            }
            .foregroundStyle(.white)
            .padding()
        }
        .onAppear { model.start() }
        .onDisappear { model.stop() }
    }

    private var currentPin: Pin? {
        locator.live.map { Pin(lat: $0.coordinate.latitude, lon: $0.coordinate.longitude, name: "Here") }
    }
}

/// Two red rings that expand and fade, like a radar.
struct PulseRings: View {
    @State private var expand = false

    var body: some View {
        ZStack {
            ring(delay: 0)
            ring(delay: 1.2)
        }
        .onAppear { expand = true }
    }

    private func ring(delay: Double) -> some View {
        Circle()
            .stroke(Theme.red, lineWidth: 2)
            .scaleEffect(expand ? 1.0 : 0.3)
            .opacity(expand ? 0 : 0.7)
            .animation(.easeOut(duration: 2.4).repeatForever(autoreverses: false).delay(delay), value: expand)
    }
}
