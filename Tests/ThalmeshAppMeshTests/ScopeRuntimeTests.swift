import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshClient
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// The runtime's upkeep over fake transports: when it pulls rosters, starts the client, publishes its epoch key
/// and says offline, and that a new link starts from the scope's saved state.
@Suite(.timeLimit(.minutes(1))) struct ScopeRuntimeTests {
    @Test func everyHubIsPulledEachRoundTheClientRunsAndTheKeyIsPublishedEachRound() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 3)
        let runtime = try fixture.factory.makeRuntime(for: fixture.scope)
        await runtime.start()
        #expect(await eventually { await fixture.timer.waits.count == 3 })
        #expect(await fixture.timer.waits == [.seconds(600), .seconds(600), .seconds(600)])
        #expect(fixture.pulls.count == 6)
        for pull in fixture.pulls {
            #expect(await pull.gets == 1)
            #expect(await pull.closes == 1)
        }
        let main = try #require(fixture.main)
        #expect(await eventually { await main.fetches > 0 })
        #expect(await main.puts == 3)
        #expect(try EpochKeyVault(scope: "scope-a", store: fixture.secrets).list().keys.count == 1)
        await runtime.stop()
    }

    @Test func withoutAHubTheClientWaitsTheRuntimeRetriesAndSaysOffline() async throws {
        let fixture = try MeshRuntimeFixture(failing: true, rounds: 2)
        let runtime = try fixture.factory.makeRuntime(for: fixture.scope)
        var states = await runtime.states().makeAsyncIterator()
        #expect(await states.next() == .connecting)
        let start = Date(timeIntervalSince1970: Double(fixture.clock.now) / 1000)
        await runtime.start()
        #expect(await states.next() == .offline(since: start))
        #expect(await eventually { await fixture.timer.waits.count == 2 })
        #expect(await fixture.timer.waits == [.seconds(30), .seconds(30)])
        #expect(await fixture.main?.connects == 0)
        await runtime.stop()
        #expect(await states.next() == nil)
    }

    @Test func aNewLinkStartsFromTheScopesSavedState() async throws {
        let fixture = try MeshRuntimeFixture()
        let saved = MeshLinkFixture()
        try saved.snapshot(from: "node-b", [("t1", "Linden", "")])
        var events = await saved.link.events().makeAsyncIterator()
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        let file = MeshLinkStateFile(folder: ScopeFolder(base: fixture.base, scope: "scope-a"))
        try file.save(await saved.link.saved())

        let (link, runtime) = try await fixture.factory.makeLink(for: fixture.scope)
        var restored = await link.events().makeAsyncIterator()
        #expect(await nextChats(&restored)?.map(\.title) == ["Linden"])
        await link.stop()
        await runtime.stop()
    }
}
