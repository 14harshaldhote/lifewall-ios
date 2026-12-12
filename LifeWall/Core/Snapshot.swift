import Foundation

/// Everything the wallpaper needs, read once per refresh.
struct Snapshot {
    var now = Date.now
    var mode: Mode = .work
    var ronin = false
    var battery = 100
    var charging = false
    var online = true
    var here: Pin?
    var altitude: Double?
    var climbToday: Double?
    var hPa: Double?
    var pressureDrop: Double?
    var baseFloors: Int?
    var steps: Int?
    var streak = 0
    var workedOutToday = false
    var reminders: [String] = []
    var focusToday = 0.0
    var focusWeek = 0.0
    var sunrise: Date?
    var sunset: Date?
    var golden: Date?
    var cardQ = ""
    var cardA = ""
}
