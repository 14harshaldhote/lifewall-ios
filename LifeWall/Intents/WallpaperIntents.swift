import AppIntents
import CoreLocation
import UniformTypeIdentifiers

enum LifeWallError: Error, CustomLocalizedStringResourceConvertible {
    case render, noLocation

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .render: return "Could not draw the wallpaper"
        case .noLocation: return "No location received"
        }
    }
}

/// Shortcuts: Get Current Location → Build Wallpaper → Set Wallpaper Photo (Lock Screen).
/// LiveActivityIntent lets it start/update the timer card while running in the background.
struct BuildWallpaper: AppIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Build Wallpaper"

    @Parameter(title: "Mode", default: .auto) var mode: Mode
    @Parameter(title: "Location") var place: CLPlacemark?

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult & ReturnsValue<IntentFile> {
        let snapshot = await Engine.refresh(force: mode, place: place)
        guard let png = Renderer.png(snapshot) else { throw LifeWallError.render }
        return .result(value: IntentFile(data: png, filename: "lifewall.png", type: .png))
    }
}

/// Focus automation: Focus on → Log Focus (On); Focus off → Log Focus (Off).
struct LogFocus: AppIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Log Focus"

    @Parameter(title: "Focus On", default: true) var on: Bool

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        let store = Store.shared
        if on { store.state.startFocus() } else { store.state.endFocus() }
        await LiveTimer.sync(mode: Engine.decide(Snapshot(here: store.state.last)))
        return .result()
    }
}

/// Ronin mode on/off without opening the app (for Focus automations).
struct SetRoninMode: AppIntent, LiveActivityIntent {
    static let title: LocalizedStringResource = "Set Ronin Mode"

    @Parameter(title: "On", default: true) var on: Bool

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        Ronin.set(on)
        await LiveTimer.sync(mode: Engine.decide(Snapshot(here: Store.shared.state.last)))
        return .result()
    }
}

struct SavePin: AppIntent {
    static let title: LocalizedStringResource = "Save Pin"

    @Parameter(title: "Pin", default: .base) var kind: PinKind
    @Parameter(title: "Location") var place: CLPlacemark
    @Parameter(title: "Name or address") var name: String?

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let c = place.location?.coordinate else { throw LifeWallError.noLocation }
        await Pins.save(kind, lat: c.latitude, lon: c.longitude, name: name ?? place.name)
        return .result()
    }
}

struct LogCity: AppIntent {
    static let title: LocalizedStringResource = "Log City"

    @Parameter(title: "Location") var place: CLPlacemark

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        guard let city = place.locality else { return .result() }
        let key = "\(Calendar.current.component(.year, from: .now))|\(city)"
        if !Store.shared.state.cities.contains(key) { Store.shared.state.cities.append(key) }
        return .result()
    }
}
