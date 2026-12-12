import Foundation

enum Fmt {
    static func hm(_ date: Date?) -> String {
        date?.formatted(date: .omitted, time: .shortened) ?? "--"
    }

    /// "5h 10m"
    static func dur(_ seconds: TimeInterval) -> String {
        let m = max(0, Int(seconds / 60))
        return "\(m / 60)h \(m % 60)m"
    }

    static func floorsText(_ f: Int) -> String {
        "\(abs(f)) floor\(abs(f) == 1 ? "" : "s") \(f > 0 ? "down" : "up")"
    }
}
