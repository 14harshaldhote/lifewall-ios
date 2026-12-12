import Foundation

/// Sunrise / sunset / golden hour, fully offline (NOAA "Almanac for Computers" method).
enum Solar {
    /// Sun 0.833° below horizon: official sunrise and sunset.
    static let sunriseZenith = 90.833
    /// Sun 6° above horizon: edge of golden hour.
    static let goldenZenith = 84.0

    static func norm(_ x: Double, _ m: Double) -> Double {
        let r = x.truncatingRemainder(dividingBy: m)
        return r < 0 ? r + m : r
    }

    /// Time the sun crosses `zenith` on the local calendar day of `date`. nil = never (polar day/night).
    static func time(_ date: Date, lat: Double, lon: Double, zenith: Double, rising: Bool,
                     calendar: Calendar = .current) -> Date? {
        guard let n = calendar.ordinality(of: .day, in: .year, for: date) else { return nil }
        let r = Double.pi / 180
        let lngHour = lon / 15
        let t = Double(n) + ((rising ? 6.0 : 18.0) - lngHour) / 24
        let m = 0.9856 * t - 3.289
        let l = norm(m + 1.916 * sin(m * r) + 0.020 * sin(2 * m * r) + 282.634, 360)
        var ra = norm(atan(0.91764 * tan(l * r)) / r, 360)
        ra = (ra + floor(l / 90) * 90 - floor(ra / 90) * 90) / 15
        let sinDec = 0.39782 * sin(l * r)
        let cosDec = cos(asin(sinDec))
        let cosH = (cos(zenith * r) - sinDec * sin(lat * r)) / (cosDec * cos(lat * r))
        guard (-1.0...1.0).contains(cosH) else { return nil }
        let h = (rising ? 360 - acos(cosH) / r : acos(cosH) / r) / 15
        let ut = norm(h + ra - 0.06571 * t - 6.622 - lngHour, 24)

        var utc = Calendar(identifier: .gregorian)
        utc.timeZone = TimeZone(identifier: "UTC")!
        let ymd = calendar.dateComponents([.year, .month, .day], from: date)
        guard let utcMidnight = utc.date(from: ymd) else { return nil }
        var out = utcMidnight.addingTimeInterval(ut * 3600)
        let dayStart = calendar.startOfDay(for: date)
        if out < dayStart { out += 86400 } else if out >= dayStart + 86400 { out -= 86400 }
        return out
    }
}
