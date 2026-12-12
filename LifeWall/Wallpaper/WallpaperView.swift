import SwiftUI
import UIKit

/// The lock screen image, drawn at 375×667 pt (rendered @2x = 750×1334 px, SE 2020 native).
/// Content sits below the clock + widget row and above the flashlight/camera buttons.
struct WallpaperView: View {
    let s: Snapshot
    let cfg: Settings
    let state: AppState

    var body: some View {
        ZStack(alignment: .topLeading) {
            background
            Group {
                if s.ronin { roninLayout } else { normalLayout }
            }
            .foregroundStyle(.white)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
            .padding(.horizontal, 26)
            .padding(.top, 265)
            .padding(.bottom, 80)
        }
        .frame(width: 375, height: 667)
    }

    @ViewBuilder private var background: some View {
        if s.ronin {
            Theme.flat(s.mode)
        } else {
            let c = Theme.colors(s.mode)
            LinearGradient(colors: [c.top, c.bottom], startPoint: .top, endPoint: .bottom)
        }
    }

    // MARK: Normal layout

    private var normalLayout: some View {
        VStack(alignment: .leading, spacing: 12) {
            label(title)
            content
            Spacer(minLength: 0)
            footer
        }
        .opacity(s.mode == .sleep ? 0.6 : 1)
    }

    private var title: String {
        switch s.mode {
        case .morning: return "MORNING LAUNCH"
        case .work, .auto: return state.focusStart == nil ? "PEAK WORK" : "DEEP WORK"
        case .study: return "NIGHT STUDY"
        case .sleep: return "SLEEP"
        case .travel: return "TRAVEL"
        case .lowBattery: return "LOW BATTERY"
        case .offline: return "OFFLINE"
        case .pack: return "PACKING"
        }
    }

    @ViewBuilder private var content: some View {
        switch s.mode {
        case .morning:
            big(s.workedOutToday ? "Workout done · \(s.streak)-day streak" : "Move first")
            if !s.workedOutToday { line("figure.strengthtraining.traditional", cfg.workout) }
            line("checklist", s.reminders.first ?? "Pick today's one hard task")
            line("sunrise", "Sunrise \(Fmt.hm(s.sunrise))")
        case .work, .auto:
            if let f = state.focusStart {
                big("Deep work since \(Fmt.hm(f))")
            } else {
                big("Top 3")
            }
            ForEach(Array(s.reminders.enumerated()), id: \.offset) { item in
                line("\(item.offset + 1).circle", item.element)
            }
            line("brain.head.profile", String(format: "Focus %.1fh today · %.1fh week", s.focusToday, s.focusWeek))
            if let steps = s.steps, ModeRules.minuteOfDay(s.now) >= 16 * 60, steps < cfg.stepGoal {
                line("figure.walk", "\(steps) steps · walk 10 min")
            }
            countdown
        case .study:
            big(s.cardQ)
            Text(s.cardA).font(.system(size: 18)).opacity(0.85)
            line("moon.zzz", "Sleep now → \(Fmt.dur(wakeIn)) till \(Fmt.hm(wake))")
            countdown
        case .sleep:
            Text(Fmt.dur(wakeIn)).font(.system(size: 64, weight: .thin)).foregroundStyle(Theme.softRed)
            Text("till \(Fmt.hm(wake)) · phone down").font(.system(size: 18)).foregroundStyle(Theme.softRed)
        case .travel:
            big(homing ?? s.here?.name ?? "On the road")
            if let tz = state.home?.tz, tz != TimeZone.current.identifier, let zone = TimeZone(identifier: tz) {
                line("clock", "Home time " + s.now.formatted(Date.FormatStyle(date: .omitted, time: .shortened, timeZone: zone)))
            }
            line("sun.horizon", "Golden \(Fmt.hm(s.golden)) · Sunset \(Fmt.hm(s.sunset))")
            if let alt = s.altitude {
                line("mountain.2", "Altitude \(Int(alt)) m" + (s.climbToday.map { " · +\(Int($0)) m today" } ?? ""))
                if alt > 3000, (s.climbToday ?? 0) > 500 {
                    line("exclamationmark.triangle", "Above 3000 m: keep daily gain ≤ 500 m")
                }
            }
            if let drop = s.pressureDrop, drop >= 2 {
                line("cloud.bolt.rain", String(format: "Pressure −%.0f hPa/3h: weather turning", drop))
            }
            line("map", "\(citiesThisYear) \(citiesThisYear == 1 ? "city" : "cities") this year")
        case .lowBattery:
            big("\(s.battery)% · save it")
            if let h = homing { line("bed.double", h) }
            line("phone", cfg.ifFound)
            line("cross.case", "Emergency: 112")
        case .offline:
            big("Offline")
            if let base = state.base {
                line("bed.double", base.name)
                line("location", String(format: "%.5f, %.5f", base.lat, base.lon))
            }
            if let h = homing { line("location.north.line", h) }
            line("phone", cfg.ifFound)
            line("cross.case", "Emergency: 112")
        case .pack:
            big("Pack check")
            ForEach(packingItems, id: \.self) { line("square", $0) }
        }
    }

    // MARK: Ronin layout — one pose, one line, one thing

    private var roninLayout: some View {
        VStack(alignment: .leading, spacing: 10) {
            label("RONIN · " + title)
            Text(RoninLines.motto(for: s.mode))
                .font(.system(size: 24, weight: .semibold, design: .serif))
                .foregroundStyle(Theme.softRed)
                .lineLimit(2)
                .minimumScaleFactor(0.7)
            line(roninFocusIcon, roninFocusText)
            HStack {
                Spacer()
                RoninFigure(pose: RoninLines.pose(for: s.mode), background: Theme.flat(s.mode), animated: false)
                    .frame(height: 170)
                Spacer()
            }
            Spacer(minLength: 0)
            footer
        }
        .opacity(s.mode == .sleep ? 0.7 : 1)
    }

    private var roninFocusIcon: String {
        switch s.mode {
        case .morning: return "figure.strengthtraining.traditional"
        case .work, .auto: return "scope"
        case .study: return "book"
        case .sleep: return "moon.zzz"
        case .travel, .offline: return "location.north.line"
        case .lowBattery: return "battery.25"
        case .pack: return "bag"
        }
    }

    private var roninFocusText: String {
        switch s.mode {
        case .morning: return s.workedOutToday ? "Done · \(s.streak)-day streak" : cfg.workout
        case .work, .auto: return s.reminders.first ?? "Choose one task and finish it"
        case .study: return "\(s.cardQ): \(s.cardA)"
        case .sleep: return "\(Fmt.dur(wakeIn)) till \(Fmt.hm(wake))"
        case .travel, .offline: return homing ?? "Pin your base to find the way back"
        case .lowBattery: return "\(s.battery)% · \(cfg.ifFound)"
        case .pack: return packingItems.prefix(3).joined(separator: " · ")
        }
    }

    // MARK: Pieces

    private var footer: some View {
        Text("Updated \(Fmt.hm(s.now)) · \(s.battery)%")
            .font(.system(size: 11))
            .opacity(0.45)
    }

    private var homing: String? {
        guard let base = state.base, let here = s.here else { return nil }
        var text = "\(base.name): \(Geo.distanceText(Geo.km(here, base))) \(Geo.compass(Geo.bearing(here, base)))"
        if let f = s.baseFloors, f != 0 { text += " · " + Fmt.floorsText(f) }
        return text
    }

    private var wake: Date { ModeRules.nextWake(after: s.now, wakeMin: cfg.wakeMin) }
    private var wakeIn: TimeInterval { wake.timeIntervalSince(s.now) }

    private var packingItems: [String] {
        cfg.packing.split(whereSeparator: \.isNewline).map(String.init).filter { !$0.isEmpty }
    }

    private var citiesThisYear: Int {
        let year = Calendar.current.component(.year, from: s.now)
        return state.cities.filter { $0.hasPrefix("\(year)|") }.count
    }

    @ViewBuilder private var countdown: some View {
        if let date = cfg.countdownDate {
            let cal = Calendar.current
            let days = cal.dateComponents([.day], from: cal.startOfDay(for: s.now), to: cal.startOfDay(for: date)).day ?? 0
            if days >= 0 { line("flag.checkered", "\(cfg.countdownTitle): \(days)d") }
        }
    }

    private func label(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12, weight: .heavy))
            .kerning(2)
            .foregroundStyle(Theme.softRed)
    }

    private func big(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 32, weight: .bold))
            .lineLimit(3)
            .minimumScaleFactor(0.5)
    }

    private func line(_ icon: String, _ text: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: icon)
                .foregroundStyle(Theme.red)
                .frame(width: 22)
            Text(text)
                .lineLimit(3)
                .fixedSize(horizontal: false, vertical: true)
        }
        .font(.system(size: 17, weight: .semibold))
    }
}

/// Turns a snapshot into PNG data for Shortcuts' "Set Wallpaper Photo".
@MainActor
enum Renderer {
    static func png(_ s: Snapshot) -> Data? {
        let store = Store.shared
        let renderer = ImageRenderer(content: WallpaperView(s: s, cfg: store.settings, state: store.state))
        renderer.scale = 2
        return renderer.uiImage?.pngData()
    }
}
