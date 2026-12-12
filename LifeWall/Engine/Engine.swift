import Foundation
import CoreLocation

/// Reads every sensor once and decides the mode.
@MainActor
enum Engine {
    static func snapshot(force: Mode = .auto, place: CLPlacemark? = nil) async -> Snapshot {
        let store = Store.shared
        let cal = Calendar.current
        var s = Snapshot()
        s.ronin = store.state.ronin

        let battery = Battery.read()
        s.battery = battery.level
        s.charging = battery.charging
        s.online = await NetworkStatus.online()

        // GPS comes from Shortcuts ("Get Current Location"), so it works in the background.
        if let loc = place?.location {
            store.state.last = Pin(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude,
                                   name: place?.locality ?? "Here", tz: TimeZone.current.identifier)
            if loc.verticalAccuracy > 0 {
                s.altitude = loc.altitude
                var alts = store.state.alts.filter { cal.isDateInToday($0.t) }
                alts.append(AltPoint(t: s.now, m: loc.altitude))
                store.state.alts = alts
                if let low = alts.map(\.m).min() { s.climbToday = loc.altitude - low }
            }
        }
        s.here = store.state.last

        // Barometer: storm trend (only if you didn't climb) and floors back to your pin.
        if let p = await Barometer.read() {
            s.hPa = p
            let point = PressurePoint(t: s.now, hPa: p, alt: s.altitude)
            var log = store.state.pressure.filter { s.now.timeIntervalSince($0.t) < 6 * 3600 }
            if let old = log.last(where: { s.now.timeIntervalSince($0.t) >= 2.5 * 3600 }) {
                var climbed = 0.0
                if let a0 = old.alt, let a1 = point.alt { climbed = abs(a1 - a0) }
                if climbed < 30 { s.pressureDrop = old.hPa - p }
            }
            log.append(point)
            store.state.pressure = log
            if let base = store.state.base, let ref = base.hPa, let saved = base.t,
               s.now.timeIntervalSince(saved) < 4 * 3600 {
                s.baseFloors = Geo.floors(pressure: p, reference: ref)
            }
        }

        if let steps = await HealthData.stepsToday() {
            store.state.steps = steps
            store.state.stepsDay = s.now
        }
        if let day = store.state.stepsDay, cal.isDateInToday(day) { s.steps = store.state.steps }
        if let w = await HealthData.workouts() {
            store.state.streak = w.streak
            if w.today { store.state.lastWorkoutDay = s.now }
        }
        s.streak = store.state.streak
        s.workedOutToday = store.state.lastWorkoutDay.map { cal.isDateInToday($0) } ?? false

        s.reminders = await RemindersData.top()
        s.focusToday = store.state.focusHours(since: cal.startOfDay(for: s.now), now: s.now)
        let weekStart = cal.dateInterval(of: .weekOfYear, for: s.now)?.start ?? s.now
        s.focusWeek = store.state.focusHours(since: weekStart, now: s.now)

        if let h = s.here {
            s.sunrise = Solar.time(s.now, lat: h.lat, lon: h.lon, zenith: Solar.sunriseZenith, rising: true)
            s.sunset = Solar.time(s.now, lat: h.lat, lon: h.lon, zenith: Solar.sunriseZenith, rising: false)
            s.golden = Solar.time(s.now, lat: h.lat, lon: h.lon, zenith: Solar.goldenZenith, rising: false)
        }
        let card = Cards.pick(s.now, deck: Cards.deck())
        s.cardQ = card.q
        s.cardA = card.a
        s.mode = force == .auto ? decide(s) : force
        return s
    }

    static func decide(_ s: Snapshot) -> Mode {
        let cfg = Store.shared.settings
        var traveling = false
        if let home = Store.shared.state.home, let here = s.here {
            traveling = Geo.km(home, here) > cfg.travelKm
        }
        return ModeRules.decide(.init(
            minuteOfDay: ModeRules.minuteOfDay(s.now),
            battery: s.battery, charging: s.charging, online: s.online, traveling: traveling,
            wakeMin: cfg.wakeMin, studyMin: cfg.studyMin, sleepMin: cfg.sleepMin
        ))
    }

    /// Full refresh used by intents and the app: snapshot → keep the live timer in sync.
    static func refresh(force: Mode = .auto, place: CLPlacemark? = nil) async -> Snapshot {
        let s = await snapshot(force: force, place: place)
        await LiveTimer.sync(mode: s.mode, now: s.now)
        return s
    }
}

/// Saves home / base pins. A base pin also creates "leaving" and "arriving" reminders.
@MainActor
enum Pins {
    static func save(_ kind: PinKind, lat: Double, lon: Double, name: String?) async {
        let store = Store.shared
        let pressure = await Barometer.read()
        let pin = Pin(lat: lat, lon: lon, name: name ?? (kind == .home ? "Home" : "Base"),
                      tz: TimeZone.current.identifier, hPa: pressure, t: .now)
        if kind == .home {
            store.state.home = pin
            return
        }
        RemindersData.remove(store.state.baseReminders)
        store.state.baseReminders = [
            RemindersData.geo("Leaving \(pin.name): pack check", notes: store.settings.packing,
                              at: pin, leaving: true),
            RemindersData.geo("Back at \(pin.name): charge power bank, plan tomorrow", notes: "",
                              at: pin, leaving: false)
        ].compactMap { $0 }
        store.state.base = pin
    }
}
