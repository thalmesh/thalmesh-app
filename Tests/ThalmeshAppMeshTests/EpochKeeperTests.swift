import Foundation
import Testing
import ThalmeshIdentity
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// When this device's epoch key is replaced and published, how long old keys stay, and that one rotation runs
/// at a time.
@Suite(.timeLimit(.minutes(1))) struct EpochKeeperTests {
    static let hour: Int64 = 3_600_000
    let t0: Int64 = 1_800_000_000_000
    let store = InMemorySecretStore()
    let publisher = RecordingPublisher()

    var vault: EpochKeyVault {
        EpochKeyVault(scope: "scope-a", store: store)
    }

    func keeper() -> EpochKeeper {
        EpochKeeper(
            vault: vault,
            signer: SoftwareSigner(),
            scope: "scope-a",
            nodeID: "app-1",
            publisher: publisher,
            intervalMs: EpochRotation.appIntervalMs)
    }

    @Test func aKeyIsMadeAtOnceReplacedEverySixHoursAndDroppedEightDaysLater() async throws {
        let keeper = keeper()
        try await keeper.rotateIfDue(now: t0)
        let first = try #require(try vault.list().keys.first)
        try await keeper.rotateIfDue(now: t0 + 5 * Self.hour)
        #expect(await publisher.count == 1)
        try await keeper.rotateIfDue(now: t0 + 6 * Self.hour)
        #expect(await publisher.count == 2)
        #expect(try vault.list().keys.count == 2)
        #expect(vault.epochKey(id: first.id)?.supersededAtUnixMs == t0 + 6 * Self.hour)
        try await keeper.rotateIfDue(now: t0 + 6 * Self.hour + EpochRotation.retentionMs)
        #expect(await publisher.count == 3)
        #expect(try vault.list().keys.count == 2)
        #expect(vault.epochKey(id: first.id) == nil)
    }

    @Test func aFailedPublishIsTriedAgainBeforeTheKeyIsDue() async throws {
        let keeper = keeper()
        await publisher.failNext()
        await #expect(throws: (any Error).self) { try await keeper.rotateIfDue(now: t0) }
        try await keeper.rotateIfDue(now: t0 + Self.hour)
        #expect(await publisher.count == 2)
        #expect(try vault.list().keys.count == 1)
    }

    @Test func oneRotationRunsAtATime() async throws {
        let keeper = keeper()
        await publisher.hold()
        async let first: Void = keeper.rotateIfDue(now: t0)
        async let second: Void = keeper.rotateIfDue(now: t0)
        #expect(await eventually { await publisher.count == 1 })
        await publisher.release()
        _ = try await (first, second)
        #expect(await publisher.count == 1)
        #expect(try vault.list().keys.count == 1)
    }
}

/// Records what is published; it can fail once or hold the publish until released.
actor RecordingPublisher: AsyncEpochKeyPublisher {
    private(set) var count = 0
    private var failing = false
    private var holding = false
    private var held: CheckedContinuation<Void, Never>?

    func publish(_ record: TMSignedRecord) async throws {
        count += 1
        if failing {
            failing = false
            throw CancellationError()
        }
        if holding {
            await withCheckedContinuation { held = $0 }
        }
    }

    func failNext() {
        failing = true
    }

    func hold() {
        holding = true
    }

    func release() {
        holding = false
        held?.resume()
        held = nil
    }
}
