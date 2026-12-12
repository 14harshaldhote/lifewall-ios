import UIKit
import Network
import CoreMotion

/// Runs a closure once, even if called from several callbacks (continuation safety).
final class Once: @unchecked Sendable {
    private var done = false
    private let lock = NSLock()

    func run(_ body: () -> Void) {
        lock.lock()
        defer { lock.unlock() }
        guard !done else { return }
        done = true
        body()
    }
}

@MainActor
enum Battery {
    static func read() -> (level: Int, charging: Bool) {
        let device = UIDevice.current
        device.isBatteryMonitoringEnabled = true
        let level = device.batteryLevel < 0 ? 100 : Int((device.batteryLevel * 100).rounded())
        let charging = device.batteryState == .charging || device.batteryState == .full
        return (level, charging)
    }
}

@MainActor
enum NetworkStatus {
    static func online() async -> Bool {
        let monitor = NWPathMonitor()
        let once = Once()
        return await withCheckedContinuation { cont in
            monitor.pathUpdateHandler = { path in
                once.run {
                    monitor.cancel()
                    cont.resume(returning: path.status == .satisfied)
                }
            }
            monitor.start(queue: .main)
            DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                once.run {
                    monitor.cancel()
                    cont.resume(returning: true)
                }
            }
        }
    }
}

/// SE 2020 has a barometer. One reading, with a timeout (may not deliver in background).
@MainActor
enum Barometer {
    static func read(timeout: Double = 3) async -> Double? {
        guard CMAltimeter.isRelativeAltitudeAvailable() else { return nil }
        let altimeter = CMAltimeter()
        let once = Once()
        return await withCheckedContinuation { cont in
            altimeter.startRelativeAltitudeUpdates(to: .main) { data, _ in
                once.run {
                    altimeter.stopRelativeAltitudeUpdates()
                    cont.resume(returning: data.map { $0.pressure.doubleValue * 10 })
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + timeout) {
                once.run {
                    altimeter.stopRelativeAltitudeUpdates()
                    cont.resume(returning: nil)
                }
            }
        }
    }
}
