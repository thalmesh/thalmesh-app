import Foundation

/// How often the link saved.
final class Saves: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    var count: Int {
        lock.withLock { value }
    }

    func add() {
        lock.withLock { value += 1 }
    }
}
