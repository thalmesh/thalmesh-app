import Foundation
import Testing
import ThalmeshIdentity
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// When this device's epoch key is replaced, that the newest is published on every call (also by a keeper of a
/// later launch), how long old keys stay, and that one rotation runs at a time.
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
        try await keeper.rotate(now: t0)
        let first = try #require(try vault.list().keys.first)
        try await keeper.rotate(now: t0 + 5 * Self.hour)
        #expect(try vault.list().keys.map(\.id) == [first.id])
        try await keeper.rotate(now: t0 + 6 * Self.hour)
        #expect(try vault.list().keys.count == 2)
        #expect(vault.epochKey(id: first.id)?.supersededAtUnixMs == t0 + 6 * Self.hour)
        try await keeper.rotate(now: t0 + 6 * Self.hour + EpochRotation.retentionMs)
        #expect(await publisher.count == 4)
        #expect(try vault.list().keys.count == 2)
        #expect(vault.epochKey(id: first.id) == nil)
    }

    @Test func aKeyThatWasNotPublishedGoesOutOnTheFirstRoundOfTheNextLaunch() async throws {
        await publisher.failNext()
        await #expect(throws: (any Error).self) { try await keeper().rotate(now: t0) }
        let key = try #require(try vault.list().keys.first)
        try await keeper().rotate(now: t0 + Self.hour)
        #expect(await publisher.count == 2)
        #expect(try vault.list().keys.map(\.id) == [key.id])
    }

    @Test func oneDamagedEntryLeavesTheReadableKeysAlone() async throws {
        try await keeper().rotate(now: t0)
        let key = try #require(try vault.list().keys.first)
        let stored = try #require(try store.data(for: SecretKeys.epochKeys("scope-a")))
        let good = try #require(String(data: stored, encoding: .utf8)?.dropFirst().dropLast())
        try store.set(Data("[\(good),{\"scalar\":5}]".utf8), for: SecretKeys.epochKeys("scope-a"))
        #expect(try vault.list().keys.map(\.id) == [key.id])
        #expect(try vault.list().unreadable.count == 1)
        try await keeper().rotate(now: t0 + 6 * Self.hour)
        #expect(try vault.list().keys.count == 2)
        #expect(try vault.list().keys.contains { $0.id == key.id })
        #expect(try vault.list().unreadable.isEmpty)
    }

    @Test func aDamagedKeyListIsReplacedByTheNextRotation() async throws {
        try store.set(Data("not json".utf8), for: SecretKeys.epochKeys("scope-a"))
        #expect(try vault.list().keys.isEmpty)
        #expect(try vault.list().unreadable.count == 1)
        try await keeper().rotate(now: t0)
        #expect(try vault.list().keys.count == 1)
        #expect(try vault.list().unreadable.isEmpty)
        #expect(await publisher.count == 1)
    }

    @Test func aFailedPublishIsTriedAgainBeforeTheKeyIsDue() async throws {
        let keeper = keeper()
        await publisher.failNext()
        await #expect(throws: (any Error).self) { try await keeper.rotate(now: t0) }
        try await keeper.rotate(now: t0 + Self.hour)
        #expect(await publisher.count == 2)
        #expect(try vault.list().keys.count == 1)
    }

    @Test func oneRotationRunsAtATime() async throws {
        let keeper = keeper()
        await publisher.hold()
        async let first: Void = keeper.rotate(now: t0)
        async let second: Void = keeper.rotate(now: t0)
        #expect(await eventually { await publisher.count == 1 })
        await publisher.release()
        _ = try await (first, second)
        #expect(await publisher.count == 1)
        #expect(try vault.list().keys.count == 1)
    }

    @Test func aCancelledCallStartsNothing() async throws {
        let keeper = keeper()
        let task = Task {
            while !Task.isCancelled {
                await Task.yield()
            }
            try await keeper.rotate(now: t0)
        }
        task.cancel()
        await #expect(throws: CancellationError.self) { try await task.value }
        #expect(await publisher.count == 0)
    }
}
