import Foundation
import ActivityKit

/// Shared by the app and the widget extension: the ticking timer card on the lock screen.
struct FocusTimerAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        var title: String
        var symbol: String
        var start: Date
        var end: Date
        /// true = show time left (sleep window); false = show elapsed (deep work).
        var countsDown: Bool
        var ronin: Bool
    }

    var name: String
}
