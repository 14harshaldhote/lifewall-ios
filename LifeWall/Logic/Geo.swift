import Foundation

/// Distance and direction between pins (pure math, no CoreLocation).
enum Geo {
    static let earthRadiusKm = 6371.0088

    /// Great-circle distance in km (haversine).
    static func km(_ a: Pin, _ b: Pin) -> Double {
        let r = Double.pi / 180
        let dLat = (b.lat - a.lat) * r
        let dLon = (b.lon - a.lon) * r
        let h = sin(dLat / 2) * sin(dLat / 2)
            + cos(a.lat * r) * cos(b.lat * r) * sin(dLon / 2) * sin(dLon / 2)
        return 2 * earthRadiusKm * asin(min(1, sqrt(h)))
    }

    /// Initial bearing from a to b, degrees clockwise from true north (0..<360).
    static func bearing(_ a: Pin, _ b: Pin) -> Double {
        let r = Double.pi / 180
        let dLon = (b.lon - a.lon) * r
        let y = sin(dLon) * cos(b.lat * r)
        let x = cos(a.lat * r) * sin(b.lat * r) - sin(a.lat * r) * cos(b.lat * r) * cos(dLon)
        return Solar.norm(atan2(y, x) / r, 360)
    }

    static func compass(_ degrees: Double) -> String {
        let names = ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
        return names[Int((Solar.norm(degrees, 360) + 22.5) / 45) % 8]
    }

    static func distanceText(_ km: Double) -> String {
        km < 1 ? "\(Int((km * 1000).rounded())) m" : String(format: "%.1f km", km)
    }

    /// Metres above a reference pressure (barometric formula).
    static func height(pressure p: Double, reference ref: Double) -> Double {
        44330 * (1 - pow(p / ref, 0.1903))
    }

    /// +n means you are n floors ABOVE the reference (assumes 3 m per floor).
    static func floors(pressure p: Double, reference ref: Double) -> Int {
        Int((height(pressure: p, reference: ref) / 3).rounded())
    }
}
