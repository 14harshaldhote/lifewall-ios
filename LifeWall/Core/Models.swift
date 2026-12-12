import Foundation

/// A saved place: home, or a base such as a hotel or parking spot.
struct Pin: Codable, Equatable {
    var lat: Double
    var lon: Double
    var name: String
    var tz: String? = nil
    /// Barometer reading (hPa) when pinned, used to count floors back to it.
    var hPa: Double? = nil
    var t: Date? = nil
}

struct FocusSession: Codable, Equatable {
    var start: Date
    var end: Date
}

struct PressurePoint: Codable, Equatable {
    var t: Date
    var hPa: Double
    var alt: Double?
}

struct AltPoint: Codable, Equatable {
    var t: Date
    var m: Double
}

/// Things the user edits in the app.
struct Settings: Codable, Equatable {
    var wakeMin = 4 * 60 + 40
    var studyMin = 19 * 60 + 30
    var sleepMin = 22 * 60 + 30
    var stepGoal = 8000
    var travelKm = 50.0
    var ifFound = "If found, call: +91 00000 00000"
    var workout = "Plank 3×40s · Glute bridge 3×15 · Bird-dog 3×10 · Squat 3×15 · Push-up 3×12"
    var packing = "Phone charger\nPower bank\nID + tickets\nCash\nEarphones\nRoom key returned"
    var countdownTitle = "Next big day"
    var countdownDate: Date? = nil
}

/// Things the app learns and remembers.
struct AppState: Codable, Equatable {
    var home: Pin?
    var base: Pin?
    var last: Pin?
    var ronin = false
    var focusStart: Date?
    var focus: [FocusSession] = []
    var cities: [String] = []
    var pressure: [PressurePoint] = []
    var alts: [AltPoint] = []
    var baseReminders: [String] = []
    var steps: Int?
    var stepsDay: Date?
    var streak = 0
    var lastWorkoutDay: Date?

    /// Hours of focus since `since`, including a running session.
    func focusHours(since: Date, now: Date = .now) -> Double {
        var secs = focus.reduce(0.0) { acc, s in
            let from = max(s.start, since)
            return s.end > from ? acc + s.end.timeIntervalSince(from) : acc
        }
        if let f = focusStart { secs += max(0, now.timeIntervalSince(max(f, since))) }
        return secs / 3600
    }

    mutating func startFocus(at start: Date = .now) {
        if focusStart == nil { focusStart = start }
    }

    /// Ends a running session; sessions under a minute are dropped, history kept 14 days.
    mutating func endFocus(at end: Date = .now) {
        guard let start = focusStart else { return }
        if end.timeIntervalSince(start) >= 60 { focus.append(FocusSession(start: start, end: end)) }
        focus.removeAll { end.timeIntervalSince($0.end) > 14 * 86400 }
        focusStart = nil
    }
}
