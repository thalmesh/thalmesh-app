import Foundation

/// Turns what the client's link does into the session's state, since the client has no state stream: a connect
/// or pull that works is connected; failures are connecting at first and offline once they lasted `grace`,
/// offline since the first of them.
struct MeshStateTracker {
    let grace: TimeInterval
    private(set) var state: MeshSessionState = .connecting
    private var troubleSince: Date?

    init(grace: TimeInterval) {
        self.grace = grace
    }

    /// The link works. Returns the new state when it changed.
    mutating func succeeded() -> MeshSessionState? {
        troubleSince = nil
        return set(.connected)
    }

    /// A connect or pull failed at `now`. Returns the new state when it changed.
    mutating func failed(at now: Date) -> MeshSessionState? {
        let since = troubleSince ?? now
        troubleSince = since
        return set(now.timeIntervalSince(since) >= grace ? .offline(since: since) : .connecting)
    }

    private mutating func set(_ next: MeshSessionState) -> MeshSessionState? {
        guard next != state else {
            return nil
        }
        state = next
        return next
    }
}
