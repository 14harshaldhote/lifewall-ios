import Foundation

/// Picks the wallpaper mode. Pure function, unit-tested.
enum ModeRules {
    struct Input {
        var minuteOfDay: Int
        var battery: Int
        var charging: Bool
        var online: Bool
        var traveling: Bool
        var wakeMin: Int
        var studyMin: Int
        var sleepMin: Int
    }

    static func decide(_ i: Input) -> Mode {
        if i.battery < 20 && !i.charging { return .lowBattery }
        if i.traveling && !i.online { return .offline }
        if within(i.minuteOfDay, i.sleepMin, i.wakeMin) { return .sleep }
        if i.traveling { return .travel }
        if within(i.minuteOfDay, i.wakeMin, i.wakeMin + 200) { return .morning }
        if within(i.minuteOfDay, i.studyMin, i.sleepMin) { return .study }
        return .work
    }

    /// True when minute m is in [a, b), handling windows that cross midnight.
    static func within(_ m: Int, _ a: Int, _ b: Int) -> Bool {
        let start = a % 1440
        let end = b % 1440
        if start == end { return false }
        return start < end ? (m >= start && m < end) : (m >= start || m < end)
    }

    static func minuteOfDay(_ date: Date, calendar: Calendar = .current) -> Int {
        calendar.component(.hour, from: date) * 60 + calendar.component(.minute, from: date)
    }

    /// Next occurrence of the wake time after `now`.
    static func nextWake(after now: Date, wakeMin: Int, calendar: Calendar = .current) -> Date {
        let today = calendar.startOfDay(for: now).addingTimeInterval(Double(wakeMin) * 60)
        return today > now ? today : today.addingTimeInterval(86400)
    }
}
