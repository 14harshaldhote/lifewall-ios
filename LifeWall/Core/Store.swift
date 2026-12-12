import Foundation

enum Route: String, Identifiable {
    case desk, homing, ronin
    var id: String { rawValue }
}

/// Single source of truth, saved to UserDefaults as JSON.
@MainActor
final class Store: ObservableObject {
    static let shared = Store()

    @Published var settings: Settings { didSet { save(settings, Keys.settings) } }
    @Published var state: AppState { didSet { save(state, Keys.state) } }
    /// Screen to open (set by intents that open the app).
    @Published var route: Route?

    private enum Keys {
        static let settings = "settings.v1"
        static let state = "state.v1"
    }

    private init() {
        settings = Store.load(Keys.settings) ?? Settings()
        state = Store.load(Keys.state) ?? AppState()
    }

    private static func load<T: Decodable>(_ key: String) -> T? {
        guard let data = UserDefaults.standard.data(forKey: key) else { return nil }
        return try? JSONDecoder().decode(T.self, from: data)
    }

    private func save<T: Encodable>(_ value: T, _ key: String) {
        if let data = try? JSONEncoder().encode(value) {
            UserDefaults.standard.set(data, forKey: key)
        }
    }
}
