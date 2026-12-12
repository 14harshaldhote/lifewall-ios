import AppIntents

/// Which card the wallpaper shows.
enum Mode: String, AppEnum, Codable {
    case auto, morning, work, study, sleep, travel, lowBattery, offline, pack

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Mode"
    static let caseDisplayRepresentations: [Mode: DisplayRepresentation] = [
        .auto: "Auto",
        .morning: "Morning Launch",
        .work: "Peak Work",
        .study: "Night Study",
        .sleep: "Sleep",
        .travel: "Travel",
        .lowBattery: "Low Battery",
        .offline: "Offline",
        .pack: "Packing"
    ]
}

extension Mode {
    /// Plain name shown in the app.
    var label: String {
        switch self {
        case .auto: return "Auto"
        case .morning: return "Morning"
        case .work: return "Work"
        case .study: return "Night study"
        case .sleep: return "Sleep"
        case .travel: return "Travel"
        case .lowBattery: return "Low battery"
        case .offline: return "Offline"
        case .pack: return "Packing"
        }
    }
}

enum PinKind: String, AppEnum {
    case base, home

    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Pin"
    static let caseDisplayRepresentations: [PinKind: DisplayRepresentation] = [
        .base: "Base (hotel or parking)",
        .home: "Home"
    ]
}
