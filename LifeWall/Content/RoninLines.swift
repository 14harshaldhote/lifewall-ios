import Foundation

/// Ronin mode: one pose, one line and one thing to do, per mode.
enum RoninLines {
    static func pose(for mode: Mode) -> RoninPose {
        switch mode {
        case .study, .sleep, .lowBattery: return .meditate
        case .travel, .offline, .pack: return .walk
        case .morning: return .train
        case .work, .auto: return .stance
        }
    }

    static func motto(for mode: Mode) -> String {
        switch mode {
        case .morning: return "Train first. The day follows."
        case .work, .auto: return "One task. One cut."
        case .study: return "Sharpen the blade tonight."
        case .sleep: return "Rest is part of the training."
        case .travel: return "Walk light. Know the way back."
        case .lowBattery: return "Save your strength."
        case .offline: return "No signal. Trust the map."
        case .pack: return "Check your gear."
        }
    }
}
