import Foundation
import CoreLocation

/// GPS: one-shot fixes for the app, live updates for Homing.
@MainActor
final class Locator: NSObject, ObservableObject, CLLocationManagerDelegate {
    static let shared = Locator()

    @Published var live: CLLocation?
    private let manager = CLLocationManager()
    private var pending: CheckedContinuation<CLLocation?, Never>?

    private override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    var authorized: Bool {
        manager.authorizationStatus == .authorizedWhenInUse || manager.authorizationStatus == .authorizedAlways
    }

    func authorize() {
        manager.requestWhenInUseAuthorization()
    }

    func once() async -> CLLocation? {
        guard authorized, pending == nil else { return nil }
        return await withCheckedContinuation { cont in
            pending = cont
            manager.requestLocation()
        }
    }

    func startLive() { manager.startUpdatingLocation() }
    func stopLive() { manager.stopUpdatingLocation() }

    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let latest = locations.last
        Task { @MainActor in
            self.live = latest
            self.pending?.resume(returning: latest)
            self.pending = nil
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        Task { @MainActor in
            self.pending?.resume(returning: nil)
            self.pending = nil
        }
    }
}
