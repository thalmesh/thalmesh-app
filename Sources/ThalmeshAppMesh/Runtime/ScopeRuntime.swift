import Foundation
import os
import ThalmeshClient

/// The mesh of one paired scope, running on this device: the client (transport, receiver, outbox and ack
/// batcher over SQLite stores in the scope's folder), the roster it trusts and this device's epoch keys. It is
/// the `MeshSession` of the scope's `MeshHostLink`; `MeshRuntimeFactory` builds both.
///
/// `start()` pulls the roster before the client starts, so no mail is judged against an empty roster; until a
/// hub answers it tries again every `retryDelay`. Then the roster is pulled every `rosterInterval` and on
/// `resume()`, and the epoch key is published every round and replaced when it is 6 hours old. Sends are taken
/// only between `start()` or `resume()` and `suspend()` or `stop()`. Call `stop()` when done with it.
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
    /// Between `start()` or `resume()` and `suspend()` or `stop()`: the client may run and sends are taken.
    var active = false
    var stopped = false
    var sendsInFlight = 0
    private var drainWaiters: [CheckedContinuation<Void, Never>] = []
    private var upkeep: Task<Void, Never>?
    private var watcher: Task<Void, Never>?
    private var lifecycle: Task<Void, Never>?

    init(parts: ScopeParts, timing: MeshRuntimeTiming) {
        self.parts = parts
        self.timing = timing
        self.folder = parts.folder
        self.recoveredFrom = parts.client.recoveredFrom
        self.tracker = MeshStateTracker(grace: timing.offlineGrace)
    }

    /// Starts the upkeep, which pulls the roster and then starts the client. Does nothing when it runs or after
    /// `stop()`. `start`, `suspend`, `resume` and `stop` run one after the other in the order they were called,
    /// so a `resume()` that comes while `suspend()` still waits for a send is not undone by the end of it.
    public func start() async {
        await inLifecycle { await $0.begin() }
    }

    /// For the app going to the background: ends the upkeep, lets the sends under way finish, sends the waiting
    /// acks and closes the link, whether or not the client ran. Sends are refused until `resume()`.
    public func suspend() async {
        await inLifecycle { await $0.pause() }
    }

    /// Starts again after `suspend()`: the client at once when a roster is known, and the upkeep, which pulls
    /// the roster first. The state starts at connecting.
    public func resume() async {
        await inLifecycle { await $0.carryOn() }
    }

    /// Ends everything for good: the upkeep, the sends under way, the client, the stores and the session's
    /// streams. Acks still waiting are not sent; call `suspend()` first for that. A second call returns when
    /// the first is done.
    public func stop() async {
        // First, also ahead of a suspend under way: the link may have stopped taking bodies, and the client waits.
        parts.sink.close()
        await inLifecycle { await $0.end() }
    }

    func startClient() async {
        guard active, !clientRunning, !stopped else {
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

    /// A send that was counted in is done.
    func sendEnded() {
        sendsInFlight -= 1
        if sendsInFlight == 0 {
            drainWaiters.forEach { $0.resume() }
            drainWaiters = []
        }
    }

    private func inLifecycle(_ work: @escaping @Sendable (ScopeRuntime) async -> Void) async {
        let previous = lifecycle
        let task = Task {
            await previous?.value
            await work(self)
        }
        lifecycle = task
        await task.value
    }

    private func begin() {
        guard !stopped, upkeep == nil else {
            return
        }
        active = true
        if watcher == nil {
            let reports = parts.reports
            watcher = Task { [weak self] in
                for await worked in reports {
                    await self?.note(worked)
                }
            }
        }
        launchUpkeep()
    }

    private func pause() async {
        // After a stop the client and the stores are closed: a suspend has nothing left to flush.
        guard !stopped else {
            return
        }
        await windDown()
        resetState()
        await parts.client.suspend()
    }

    private func carryOn() async {
        guard !stopped, upkeep == nil else {
            return
        }
        active = true
        resetState()
        if await parts.rosters.current != nil {
            await startClient()
        }
        begin()
    }

    private func end() async {
        guard !stopped else {
            return
        }
        stopped = true
        await windDown()
        watcher?.cancel()
        watcher = nil
        await parts.client.stop()
        await parts.closeStores()
        parts.inboundEnd.finish()
        stateListener?.finish()
        stateListener = nil
    }

    /// Starts the upkeep loop. It holds the runtime only while a round runs, so a dropped runtime ends it.
    private func launchUpkeep() {
        let timing = timing
        upkeep = Task { [weak self] in
            while !Task.isCancelled {
                guard let delay = await self?.upkeepRound() else {
                    return
                }
                do {
                    try await timing.sleep(delay)
                } catch {
                    return
                }
            }
        }
    }

    /// Refuses new sends, ends the upkeep and the pulls and publishes it waits for, and waits for the sends
    /// under way, so that nothing connects or writes to a store after the client is closed.
    private func windDown() async {
        active = false
        let ending = upkeep
        upkeep = nil
        ending?.cancel()
        await parts.rosters.cancel()
        await parts.epochs.cancel()
        await ending?.value
        while sendsInFlight > 0 {
            await withCheckedContinuation { drainWaiters.append($0) }
        }
        clientRunning = false
    }

    /// The tracker starts over, so the grace before offline starts fresh.
    private func resetState() {
        let before = tracker.state
        tracker = MeshStateTracker(grace: timing.offlineGrace)
        if tracker.state != before {
            stateListener?.yield(tracker.state)
        }
    }
}
