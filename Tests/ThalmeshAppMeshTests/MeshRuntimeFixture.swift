import Foundation
import ThalmeshClient
import ThalmeshIdentity
@testable import ThalmeshAppMesh

/// A paired scope with two hubs, its keys in memory, a temporary folder for its files, a clock that the
/// runtime's timer moves on, and fake transports. The timer ends the upkeep after `rounds` waits.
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
    private let lock = NSLock()
    private var made: [FakeTransport] = []

    init(failing: Bool = false, hubCA: Data? = HubCAFixture.pem, rounds: Int = 3) throws {
        self.failing = failing
        timer = TestTimer(clock: clock, rounds: rounds)
        _ = try NatsUserKey.make(scope: "scope-a", store: secrets)
        _ = try DeviceIdentity(store: secrets, useSecureEnclave: false).makeSigner(scope: "scope-a")
        scope = PairedScope(
            scope: "scope-a",
            rootPublicKey: SoftwareSigner().publicKey.sec1,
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

    /// The client's transport: the one made for every hub.
    var main: FakeTransport? {
        lock.withLock { made.first { $0.hubs.count > 1 } }
    }

    /// The transports made to pull one hub's roster.
    var pulls: [FakeTransport] {
        lock.withLock { made.filter { $0.hubs.count == 1 } }
    }

    private func make(_ hubs: [URL]) -> FakeTransport {
        let transport = FakeTransport(hubs: hubs, failing: failing)
        lock.withLock { made.append(transport) }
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

/// A timer that returns at once after moving the clock on, and ends the waiting task after `rounds` waits.
actor TestTimer {
    private let clock: TestClock
    private let rounds: Int
    private(set) var waits: [Duration] = []

    init(clock: TestClock, rounds: Int) {
        self.clock = clock
        self.rounds = rounds
    }

    func sleep(_ duration: Duration) async throws {
        waits.append(duration)
        clock.advance(duration)
        guard waits.count < rounds else {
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
