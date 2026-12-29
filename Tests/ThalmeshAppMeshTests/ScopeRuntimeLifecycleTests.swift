import Foundation
import Testing
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// Suspend, resume and stop of the runtime: what each does with the upkeep, the link and the sends under way.
@Suite(.timeLimit(.minutes(1))) struct ScopeRuntimeLifecycleTests {
    let body = TMBody.with {
        $0.kind = TMKinds.tabSay
        $0.lane = "app-1"
        $0.messageClass = .request
        $0.payload = Data([1])
    }

    @Test func suspendEndsTheUpkeepFlushesTheAcksAndClosesTheLink() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 1, parking: true)
        let runtime = try await fixture.runningRuntime()
        let main = try #require(fixture.main)
        #expect(await main.closes == 0)
        await runtime.suspend()
        #expect(await fixture.timer.cancelled == 1)
        #expect(await main.flushes == 1)
        #expect(await main.closes >= 1)
        await runtime.stop()
    }

    @Test func suspendClosesTheLinkEvenWhenTheClientNeverRan() async throws {
        let fixture = try MeshRuntimeFixture(failing: true)
        let runtime = try fixture.factory.makeRuntime(for: fixture.scope)
        await runtime.start()
        await runtime.suspend()
        let main = try #require(fixture.main)
        #expect(await main.closes >= 1)
        #expect(await main.flushes == 1)
        await runtime.stop()
    }

    @Test func resumePullsTheRosterAgainAndStartsTheClient() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 1)
        let runtime = try await fixture.runningRuntime()
        let main = try #require(fixture.main)
        await runtime.suspend()
        let pulls = fixture.pulls.count
        let fetches = await main.fetches
        await runtime.resume()
        #expect(await eventually { fixture.pulls.count == pulls + 2 })
        #expect(await eventually { await main.fetches > fetches })
        await runtime.stop()
    }

    @Test func stopEndsTheUpkeepAndClosesEveryTransportWithoutFlushing() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 1, parking: true)
        let runtime = try await fixture.runningRuntime()
        let main = try #require(fixture.main)
        await runtime.stop()
        #expect(await fixture.timer.cancelled == 1)
        #expect(await main.closes >= 1)
        #expect(await main.flushes == 0)
        for pull in fixture.pulls {
            #expect(await pull.closes == 1)
        }
        let pulls = fixture.pulls.count
        await runtime.resume()
        #expect(fixture.pulls.count == pulls)
    }

    @Test func stopWaitsForASendUnderWayAndNothingReconnectsAfterIt() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 1)
        let runtime = try await fixture.runningRuntime()
        let main = try #require(fixture.main)
        await main.holdConnects()
        async let outcome = FakeTransport.$holdsHere.withValue(true) { await runtime.send(body, to: "node-b") }
        #expect(await eventually { await main.heldConnects == 1 })
        async let stopping: Void = runtime.stop()
        try await Task.sleep(for: .milliseconds(100))
        #expect(await main.closes == 0)
        #expect(await runtime.send(body, to: "node-b") == .refused(MeshSendOutcome.stopped))
        await main.releaseConnects()
        await stopping
        #expect(await outcome != .accepted)
        #expect(await main.closes >= 1)
        let connects = await main.connects
        try await Task.sleep(for: .milliseconds(100))
        #expect(await main.connects == connects)
    }

    @Test func suspendWaitsForASendUnderWayToo() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 1)
        let runtime = try await fixture.runningRuntime()
        let main = try #require(fixture.main)
        await main.holdConnects()
        async let outcome = FakeTransport.$holdsHere.withValue(true) { await runtime.send(body, to: "node-b") }
        #expect(await eventually { await main.heldConnects == 1 })
        async let suspending: Void = runtime.suspend()
        try await Task.sleep(for: .milliseconds(100))
        #expect(await main.closes == 0)
        await main.releaseConnects()
        await suspending
        #expect(await outcome != .accepted)
        #expect(await main.closes >= 1)
        await runtime.stop()
    }

    @Test func aSecondStatesCallEndsTheFirstStream() async throws {
        let fixture = try MeshRuntimeFixture()
        let runtime = try fixture.factory.makeRuntime(for: fixture.scope)
        var first = await runtime.states().makeAsyncIterator()
        #expect(await first.next() == .connecting)
        var second = await runtime.states().makeAsyncIterator()
        #expect(await first.next() == nil)
        #expect(await second.next() == .connecting)
        await runtime.stop()
    }

    @Test func suspendStartsTheStateOverAtConnecting() async throws {
        let fixture = try MeshRuntimeFixture(failing: true, rounds: 2)
        let runtime = try fixture.factory.makeRuntime(for: fixture.scope)
        var states = await runtime.states().makeAsyncIterator()
        #expect(await states.next() == .connecting)
        let start = Date(timeIntervalSince1970: Double(fixture.clock.now) / 1000)
        await runtime.start()
        #expect(await states.next() == .offline(since: start))
        await runtime.suspend()
        #expect(await states.next() == .connecting)
        await runtime.stop()
    }
}
