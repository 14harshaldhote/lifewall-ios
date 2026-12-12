import SwiftUI

@main
struct LifeWallApp: App {
    var body: some Scene {
        WindowGroup {
            RootView()
                .preferredColorScheme(.dark)
                .tint(Theme.red)
        }
    }
}

/// Asks for everything once: location, Health, Reminders, Motion; seeds the revision cards file.
@MainActor
enum Permissions {
    static func requestAll() async {
        Locator.shared.authorize()
        await HealthData.authorize()
        await RemindersData.authorize()
        _ = await Barometer.read()   // triggers the Motion & Fitness prompt
        Cards.seed()
    }
}
