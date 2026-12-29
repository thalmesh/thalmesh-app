import Foundation

/// A `LineCache` in memory: for tests, previews and the demo host.
public final class MemoryLineCache: LineCache, @unchecked Sendable {
    private let lock = NSLock()
    private var kept: [ChatID: [ChatLine]] = [:]
    private let limit: Int

    /// - Parameter limit: how many of the newest lines it keeps per chat.
    public init(limit: Int = 200) {
        self.limit = limit
    }

    public func load(_ chat: ChatID) -> [ChatLine] {
        lock.withLock { kept[chat] ?? [] }
    }

    public func save(_ lines: [ChatLine], for chat: ChatID) {
        let tail = Array(lines.suffix(limit))
        lock.withLock { kept[chat] = tail }
    }
}
