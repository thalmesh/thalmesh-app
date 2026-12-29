import Foundation

/// An `AssistantPictureStore` in memory, for tests and the demo. Nothing survives the process.
public final class MemoryAssistantPictureStore: AssistantPictureStore, @unchecked Sendable {
    private let lock = NSLock()
    private var pictures: [String: AssistantPicture] = [:]

    public init() {}

    public func set(_ picture: AssistantPicture, forScope scope: String) {
        lock.withLock { pictures[scope] = picture }
    }

    public func remove(scope: String) {
        lock.withLock { pictures[scope] = nil }
    }

    public func picture(forScope scope: String) -> AssistantPicture? {
        lock.withLock { pictures[scope] }
    }
}
