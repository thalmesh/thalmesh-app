import Foundation
import os
import ThalmeshClient

/// The mesh of one paired scope, running on this device: the client (transport, receiver, outbox and ack
/// batcher over SQLite stores in the scope's folder), the roster it trusts and this device's epoch keys. It is
/// the `MeshSession` of the scope's `MeshHostLink`; `MeshRuntimeFactory` builds both.
///
/// `start()` pulls the roster before the client starts, so no mail is judged against an empty roster; until a
/// hub answers it tries again every `retryDelay`. Then the roster is pulled every `rosterInterval` and on
/// `resume()`, and the epoch key is replaced when it is 6 hours old. Call `stop()` when done with it.
public actor ScopeRuntime {
    static let log = Logger(subsystem: "thalmesh-app", category: "mesh-runtime")

    /// The folder of the scope's files.
    public nonisolated let folder: ScopeFolder
    /// Damaged databases the stores moved aside when they opened. When it is not empty, unsent messages or the
    /// inbox's memory of what came were lost: tell the user.
    public nonisolated let recoveredFrom: [URL]
    let parts: ScopeParts
    let timing: MeshRuntimeTiming
    var tracker: MeshStateTracker
    var stateListener: AsyncStream<MeshSessionState>.Continuation?
    var clientRunning = false
    var stopped = false
    private var upkeep: Task<Void, Never>?
    private var watcher: Task<Void, Never>?

    init(parts: ScopeParts, timing: MeshRuntimeTiming) {
        self.parts = parts
        self.timing = timing
        self.folder = parts.folder
        self.recoveredFrom = parts.client.recoveredFrom
        self.tracker = MeshStateTracker(grace: timing.offlineGrace)
    }

    /// Starts the upkeep, which pulls the roster and then starts the client. Does nothing when it runs or after
    /// `stop()`.
    public func start() {
        guard !stopped, upkeep == nil else {
            return
        }
        if watcher == nil {
            let reports = parts.reports
            watcher = Task { [weak self] in
                for await worked in reports {
                    await self?.note(worked)
                }
            }
        }
        upkeep = Task { [weak self] in
            await self?.runUpkeep()
        }
    }

    /// For the app going to the background: ends the upkeep, sends the waiting acks and closes the link.
    public func suspend() async {
        upkeep?.cancel()
        upkeep = nil
        guard clientRunning else {
            return
        }
        clientRunning = false
        await parts.client.suspend()
    }

    /// Starts again after `suspend()`: the client at once when a roster is known, and the upkeep, which pulls
    /// the roster first.
    public func resume() async {
        guard !stopped, upkeep == nil else {
            return
        }
        if await parts.rosters.current != nil {
            await startClient()
        }
        start()
    }

    /// Ends everything for good: the upkeep, the client, the stores and the session's streams. Acks still
    /// waiting are not sent; call `suspend()` first for that.
    public func stop() async {
        guard !stopped else {
            return
        }
        stopped = true
        upkeep?.cancel()
        upkeep = nil
        watcher?.cancel()
        watcher = nil
        clientRunning = false
        await parts.client.stop()
        await parts.closeStores()
        parts.inboundEnd.finish()
        stateListener?.finish()
        stateListener = nil
    }

    func startClient() async {
        guard !clientRunning, !stopped else {
            return
        }
        clientRunning = true
        await parts.client.start()
    }

    /// Whether a connect or pull worked, into the session's state.
    func note(_ worked: Bool) {
        let now = Date(timeIntervalSince1970: Double(timing.now()) / 1000)
        if let next = worked ? tracker.succeeded() : tracker.failed(at: now) {
            stateListener?.yield(next)
        }
    }
}
