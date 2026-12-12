import XCTest
@testable import LifeWall

final class SolarTests: XCTestCase {
    private var ist: Calendar {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        return cal
    }

    private func date(_ y: Int, _ m: Int, _ d: Int, _ h: Int = 12) -> Date {
        ist.date(from: DateComponents(year: y, month: m, day: d, hour: h))!
    }

    /// Minutes after local midnight, with seconds as a fraction.
    private func minutes(_ date: Date?) -> Double {
        guard let date else { return -1 }
        return date.timeIntervalSince(ist.startOfDay(for: date)) / 60
    }

    /// Nagpur, 12 Dec: sunrise ≈ 06:41, sunset ≈ 17:33 IST (within 2 minutes).
    func testNagpurDecember() {
        let day = date(2026, 12, 12)
        let rise = Solar.time(day, lat: 21.15, lon: 79.09, zenith: Solar.sunriseZenith, rising: true, calendar: ist)
        let set = Solar.time(day, lat: 21.15, lon: 79.09, zenith: Solar.sunriseZenith, rising: false, calendar: ist)
        XCTAssertEqual(minutes(rise), 6 * 60 + 41, accuracy: 2)
        XCTAssertEqual(minutes(set), 17 * 60 + 33, accuracy: 2)
    }

    func testGoldenHourBeforeSunset() {
        let day = date(2026, 12, 12)
        let golden = Solar.time(day, lat: 21.15, lon: 79.09, zenith: Solar.goldenZenith, rising: false, calendar: ist)!
        let set = Solar.time(day, lat: 21.15, lon: 79.09, zenith: Solar.sunriseZenith, rising: false, calendar: ist)!
        XCTAssertLessThan(golden, set)
        XCTAssertLessThan(set.timeIntervalSince(golden), 3600)
    }

    func testResultStaysOnSameLocalDay() {
        let day = date(2026, 6, 21)
        let rise = Solar.time(day, lat: 18.52, lon: 73.86, zenith: Solar.sunriseZenith, rising: true, calendar: ist)!
        XCTAssertTrue(ist.isDate(rise, inSameDayAs: day))
    }

    func testPolarNightReturnsNil() {
        let day = date(2026, 12, 21)
        XCTAssertNil(Solar.time(day, lat: 78.2, lon: 15.6, zenith: Solar.sunriseZenith, rising: true, calendar: ist))
    }
}

final class GeoTests: XCTestCase {
    let nagpur = Pin(lat: 21.1458, lon: 79.0882, name: "Nagpur")
    let pune = Pin(lat: 18.5204, lon: 73.8567, name: "Pune")

    func testDistanceNagpurPune() {
        XCTAssertEqual(Geo.km(nagpur, pune), 620, accuracy: 15)
    }

    func testBearingAndCompass() {
        let b = Geo.bearing(nagpur, pune)
        XCTAssertEqual(b, 242, accuracy: 4)
        XCTAssertEqual(Geo.compass(b), "SW")
        XCTAssertEqual(Geo.compass(0), "N")
        XCTAssertEqual(Geo.compass(359), "N")
        XCTAssertEqual(Geo.compass(90), "E")
    }

    func testDistanceText() {
        XCTAssertEqual(Geo.distanceText(0.35), "350 m")
        XCTAssertEqual(Geo.distanceText(1.24), "1.2 km")
    }

    func testFloors() {
        XCTAssertEqual(Geo.floors(pressure: 1013.25, reference: 1013.25), 0)
        // ~0.72 hPa lower ≈ 6 m higher ≈ 2 floors above the pin
        XCTAssertEqual(Geo.floors(pressure: 1012.53, reference: 1013.25), 2)
        XCTAssertEqual(Geo.floors(pressure: 1013.97, reference: 1013.25), -2)
    }
}

final class ModeRulesTests: XCTestCase {
    private func input(_ h: Int, _ m: Int = 0, battery: Int = 80, charging: Bool = false,
                       online: Bool = true, traveling: Bool = false) -> ModeRules.Input {
        .init(minuteOfDay: h * 60 + m, battery: battery, charging: charging, online: online,
              traveling: traveling, wakeMin: 4 * 60 + 40, studyMin: 19 * 60 + 30, sleepMin: 22 * 60 + 30)
    }

    func testDaySchedule() {
        XCTAssertEqual(ModeRules.decide(input(4, 30)), .sleep)
        XCTAssertEqual(ModeRules.decide(input(4, 40)), .morning)
        XCTAssertEqual(ModeRules.decide(input(7, 59)), .morning)
        XCTAssertEqual(ModeRules.decide(input(8, 0)), .work)
        XCTAssertEqual(ModeRules.decide(input(19, 29)), .work)
        XCTAssertEqual(ModeRules.decide(input(19, 30)), .study)
        XCTAssertEqual(ModeRules.decide(input(22, 30)), .sleep)
        XCTAssertEqual(ModeRules.decide(input(0, 15)), .sleep)
    }

    func testPriorities() {
        XCTAssertEqual(ModeRules.decide(input(11, battery: 14)), .lowBattery)
        XCTAssertEqual(ModeRules.decide(input(11, battery: 14, charging: true)), .work)
        XCTAssertEqual(ModeRules.decide(input(11, traveling: true)), .travel)
        XCTAssertEqual(ModeRules.decide(input(11, online: false, traveling: true)), .offline)
        XCTAssertEqual(ModeRules.decide(input(23, traveling: true)), .sleep)
    }

    func testWithinCrossesMidnight() {
        XCTAssertTrue(ModeRules.within(23 * 60, 22 * 60, 5 * 60))
        XCTAssertTrue(ModeRules.within(1 * 60, 22 * 60, 5 * 60))
        XCTAssertFalse(ModeRules.within(12 * 60, 22 * 60, 5 * 60))
        XCTAssertFalse(ModeRules.within(10, 10, 10))
    }

    func testNextWake() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "Asia/Kolkata")!
        let night = cal.date(from: DateComponents(year: 2026, month: 12, day: 12, hour: 23, minute: 30))!
        let wake = ModeRules.nextWake(after: night, wakeMin: 280, calendar: cal)
        XCTAssertEqual(wake.timeIntervalSince(night), 5 * 3600 + 10 * 60)
    }
}

final class FocusAndStreakTests: XCTestCase {
    func testFocusHoursIncludesRunningSession() {
        let now = Date(timeIntervalSince1970: 1_800_000_000)
        var state = AppState()
        state.focus = [FocusSession(start: now.addingTimeInterval(-7200), end: now.addingTimeInterval(-3600))]
        state.focusStart = now.addingTimeInterval(-1800)
        XCTAssertEqual(state.focusHours(since: now.addingTimeInterval(-86400), now: now), 1.5, accuracy: 0.001)
        // Only counts the part after `since`
        XCTAssertEqual(state.focusHours(since: now.addingTimeInterval(-5400), now: now), 1.0, accuracy: 0.001)
    }

    func testEndFocusDropsTinySessions() {
        var state = AppState()
        let start = Date()
        state.focusStart = start
        state.endFocus(at: start.addingTimeInterval(30))
        XCTAssertTrue(state.focus.isEmpty)
        XCTAssertNil(state.focusStart)
        state.startFocus(at: start)
        state.endFocus(at: start.addingTimeInterval(600))
        XCTAssertEqual(state.focus.count, 1)
    }

    func testStreak() {
        var cal = Calendar(identifier: .gregorian)
        cal.timeZone = TimeZone(identifier: "UTC")!
        let today = cal.startOfDay(for: Date(timeIntervalSince1970: 1_800_000_000))
        func day(_ offset: Int) -> Date { cal.date(byAdding: .day, value: offset, to: today)! }
        XCTAssertEqual(Streak.count(days: [day(0), day(-1), day(-2)], today: today, calendar: cal), 3)
        XCTAssertEqual(Streak.count(days: [day(-1), day(-2)], today: today, calendar: cal), 2)
        XCTAssertEqual(Streak.count(days: [day(-2)], today: today, calendar: cal), 0)
        XCTAssertEqual(Streak.count(days: [], today: today, calendar: cal), 0)
    }

    func testCards() {
        let deck = Cards.parse("Q1 | A1\nnot a card\nQ2|A2")
        XCTAssertEqual(deck.count, 2)
        let card = Cards.pick(Date(timeIntervalSince1970: 3600), deck: deck)
        XCTAssertEqual(card.q, "Q2")
        XCTAssertEqual(card.a, "A2")
        XCTAssertEqual(Cards.pick(.now, deck: []).q, "")
    }

    func testSleepWindowLength() {
        XCTAssertEqual(LiveTimer.minutesBetween(19 * 60 + 30, 4 * 60 + 40), 550)
        XCTAssertEqual(LiveTimer.minutesBetween(60, 120), 60)
    }
}
