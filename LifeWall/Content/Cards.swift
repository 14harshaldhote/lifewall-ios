import Foundation

/// Night-study revision cards. Edit Documents/cards.txt in the Files app (one card per line: "Question | Answer").
enum Cards {
    static let defaults = [
        "Virtual threads (Java 21) | Cheap JVM threads for blocking I/O; watch pinning in synchronized",
        "@Transactional self-call | Skips the Spring proxy → no transaction. Call it from another bean",
        "N+1 queries | 1 parent + N child queries. Fix: JOIN FETCH or entity graph",
        "Optimistic locking | @Version column; update fails if the row changed",
        "Idempotency key | Client sends a unique key so retries never double-process",
        "Cache-aside | Read cache → miss → read DB → write cache",
        "Kafka ordering | Only inside one partition; same key → same partition",
        "CAP | During a network split, pick consistency or availability",
        "Token bucket | Tokens refill at a fixed rate; each request spends one; allows bursts",
        "1M requests/day | ≈ 12 req/s average; plan 5–10× for peak",
        "FastAPI async def | Never call blocking code inside; use def or a thread pool",
        "Python GIL | One thread runs Python code at a time; use processes for CPU work"
    ]

    static var url: URL { URL.documentsDirectory.appending(path: "cards.txt") }

    static func seed() {
        guard !FileManager.default.fileExists(atPath: url.path()) else { return }
        try? defaults.joined(separator: "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    static func deck() -> [String] {
        let text = (try? String(contentsOf: url, encoding: .utf8)) ?? ""
        let lines = parse(text)
        return lines.isEmpty ? defaults : lines
    }

    static func parse(_ text: String) -> [String] {
        text.split(whereSeparator: \.isNewline).map(String.init).filter { $0.contains("|") }
    }

    /// A different card every hour.
    static func pick(_ now: Date, deck: [String]) -> (q: String, a: String) {
        guard !deck.isEmpty else { return ("", "") }
        let index = Int(now.timeIntervalSince1970 / 3600) % deck.count
        let parts = deck[index].split(separator: "|", maxSplits: 1)
            .map { $0.trimmingCharacters(in: .whitespaces) }
        return (parts.first ?? "", parts.count > 1 ? parts[1] : "")
    }
}
