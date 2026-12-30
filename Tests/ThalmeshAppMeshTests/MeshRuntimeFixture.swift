import Foundation
import Testing
import ThalmeshClient
import ThalmeshIdentity
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// A paired scope with two hubs, its keys in memory, a temporary folder for its files, a clock that the
/// runtime's timer moves on, and fake transports. After `rounds` waits the timer ends the upkeep, or with
/// `parking` keeps it waiting until it is cancelled. The hubs' roster is empty, or with `knowingNodeB` has a
/// `node-b` that messages can be sealed to.
final class MeshRuntimeFixture: @unchecked Sendable {
    static let hubA = PairedHub(
        nodeID: "hub-a", appWebSocketURLs: ["wss://hub-a.example.net/app", "https://hub-a.example.net/"])
    static let hubB = PairedHub(nodeID: "hub-b", appWebSocketURLs: ["wss://hub-b.example.net/app"])

    let base = FileManager.default.temporaryDirectory.appendingPathComponent("mesh-runtime-" + UUID().uuidString)
    let secrets = InMemorySecretStore()
    let clock = TestClock()
    let timer: TestTimer
    let failing: Bool
    let scope: PairedScope
    private let records: [TMSignedRecord]
    private let lock = NSLock()
    private var made: [FakeTransport] = []
    private var holdingPulls = false

    init(
        failing: Bool = false, hubCA: Data? = HubCAFixture.pem, rounds: Int = 3, parking: Bool = false,
        knowingNodeB: Bool = false
    ) throws {
        self.failing = failing
        timer = TestTimer(clock: clock, rounds: rounds, parking: parking)
        _ = try NatsUserKey.make(scope: "scope-a", store: secrets)
        _ = try DeviceIdentity(store: secrets, useSecureEnclave: false).makeSigner(scope: "scope-a")
        let peers = try knowingNodeB ? PeerRoster(now: clock.now) : nil
        records = peers?.records ?? []
        scope = PairedScope(
            scope: "scope-a",
            rootPublicKey: (peers?.root ?? SoftwareSigner()).publicKey.sec1,
            nodeID: "app-1",
            mailbox: "mb-app",
            natsUser: "U",
            hubs: [Self.hubA, Self.hubB],
            hubCAPem: hubCA)
    }

    deinit {
        try? FileManager.default.removeItem(at: base)
    }

    var factory: MeshRuntimeFactory {
        var timing = MeshRuntimeTiming()
        let clock = clock
        let timer = timer
        timing.now = { clock.now }
        timing.sleep = { try await timer.sleep($0) }
        return MeshRuntimeFactory(
            secrets: secrets,
            identity: DeviceIdentity(store: secrets, useSecureEnclave: false),
            base: base,
            timing: timing,
            makeTransport: { [self] config in make(config.hubs.urls) })
    }

    /// A started runtime that did its first round: the roster is known and the client runs. Use `rounds: 1`.
    func runningRuntime() async throws -> ScopeRuntime {
        let runtime = try factory.makeRuntime(for: scope)
        await runtime.start()
        let fetching = await eventually { [self] in
            guard await timer.waits.count == 1, let main = self.main else {
                return false
            }
            return await main.fetches > 0
        }
        #expect(fetching)
        return runtime
    }

    /// The client's transport: the one made for every hub.
    var main: FakeTransport? {
        lock.withLock { made.first { $0.hubs.count > 1 } }
    }

    /// The transports made to pull one hub's roster.
    var pulls: [FakeTransport] {
        lock.withLock { made.filter { $0.hubs.count == 1 } }
    }

    /// Makes the connects of the roster pulls wait until `releaseAll()` of their transport.
    func holdPulls() {
        lock.withLock { holdingPulls = true }
    }

    private func make(_ hubs: [URL]) -> FakeTransport {
        let transport = lock.withLock {
            let transport = FakeTransport(
                hubs: hubs, failing: failing, holdingEveryConnect: holdingPulls && hubs.count == 1,
                records: records)
            made.append(transport)
            return transport
        }
        return transport
    }
}

/// Unix ms that only the test timer moves.
final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var ms: Int64 = 1_800_000_000_000

    var now: Int64 {
        lock.withLock { ms }
    }

    func advance(_ duration: Duration) {
        lock.withLock { ms += duration.components.seconds * 1000 }
    }
}

/// A timer that returns at once after moving the clock on. At the `rounds`th wait it ends the waiting task, or
/// with `parking` waits until the task is cancelled (and counts that).
actor TestTimer {
    private let clock: TestClock
    private let rounds: Int
    private let parking: Bool
    private(set) var waits: [Duration] = []
    private(set) var cancelled = 0

    init(clock: TestClock, rounds: Int, parking: Bool = false) {
        self.clock = clock
        self.rounds = rounds
        self.parking = parking
    }

    func sleep(_ duration: Duration) async throws {
        waits.append(duration)
        clock.advance(duration)
        guard waits.count < rounds else {
            if parking {
                do {
                    try await Task.sleep(for: .seconds(3600))
                } catch {
                    cancelled += 1
                    throw error
                }
            }
            throw CancellationError()
        }
        await Task.yield()
    }
}

/// Waits until `condition` holds, up to five seconds; returns whether it did.
@discardableResult
func eventually(_ condition: @Sendable () async -> Bool) async -> Bool {
    for _ in 0..<500 {
        if await condition() {
            return true
        }
        try? await Task.sleep(for: .milliseconds(10))
    }
    return false
}
