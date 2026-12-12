import AppIntents

/// Opens the app straight into a screen. Add these to Control Center via the Shortcuts control.
struct OpenRonin: AppIntent {
    static let title: LocalizedStringResource = "Open Ronin"
    static let openAppWhenRun = true

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        Ronin.set(true)
        Store.shared.route = .ronin
        return .result()
    }
}

struct OpenDesk: AppIntent {
    static let title: LocalizedStringResource = "Open Desk Mode"
    static let openAppWhenRun = true

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        Store.shared.route = .desk
        return .result()
    }
}

struct OpenHoming: AppIntent {
    static let title: LocalizedStringResource = "Open Homing"
    static let openAppWhenRun = true

    init() {}

    @MainActor
    func perform() async throws -> some IntentResult {
        Store.shared.route = .homing
        return .result()
    }
}

/// Phrases for Siri and Spotlight.
struct LifeWallShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: OpenRonin(), phrases: ["Start Ronin in \(.applicationName)"],
                    shortTitle: "Ronin", systemImageName: "figure.mind.and.body")
        AppShortcut(intent: OpenHoming(), phrases: ["Find my base with \(.applicationName)"],
                    shortTitle: "Homing", systemImageName: "location.north.line")
        AppShortcut(intent: OpenDesk(), phrases: ["Start desk mode in \(.applicationName)"],
                    shortTitle: "Desk Mode", systemImageName: "clock")
    }
}
