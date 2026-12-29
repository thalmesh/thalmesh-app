import Foundation
import Testing
import ThalmeshClient
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// What sending through the runtime does: refused before it runs, while suspended and after stop, and the
/// refusals that the client's own errors become.
@Suite(.timeLimit(.minutes(1))) struct ScopeRuntimeSendTests {
    let body = TMBody.with {
        $0.kind = TMKinds.tabSay
        $0.lane = "app-1"
        $0.messageClass = .request
        $0.payload = Data([1])
    }

    @Test func aSendBeforeTheStartIsRefusedAndOpensNoConnection() async throws {
        let fixture = try MeshRuntimeFixture()
        let runtime = try fixture.factory.makeRuntime(for: fixture.scope)
        #expect(await runtime.send(body, to: "node-b") == .refused(MeshSendOutcome.notRunning))
        #expect(await fixture.main?.connects == 0)
        #expect(fixture.pulls.isEmpty)
        await runtime.stop()
    }

    @Test func aSendWithoutARosterOrAfterStopIsRefused() async throws {
        let fixture = try MeshRuntimeFixture(failing: true)
        let runtime = try fixture.factory.makeRuntime(for: fixture.scope)
        await runtime.start()
        #expect(await runtime.send(body, to: "node-b") == .refused(MeshSendOutcome.noRoster))
        await runtime.stop()
        #expect(await runtime.send(body, to: "node-b") == .refused(MeshSendOutcome.stopped))
    }

    @Test func aSendWhileSuspendedIsRefusedAndOpensNoConnection() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 1)
        let runtime = try await fixture.runningRuntime()
        let main = try #require(fixture.main)
        await runtime.suspend()
        let connects = await main.connects
        #expect(await runtime.send(body, to: "node-b") == .refused(MeshSendOutcome.notRunning))
        #expect(await main.connects == connects)
        #expect(await main.published == 0)
        await runtime.stop()
    }

    @Test func theClientsOwnErrorsBecomeRefusals() async throws {
        let fixture = try MeshRuntimeFixture(rounds: 1)
        let runtime = try await fixture.runningRuntime()
        var stamped = body
        stamped.seq = 5
        var laneless = body
        laneless.lane = ""
        let cases: [(TMBody, ThalmeshClient.SendError)] = [
            (body, .unknownNode("node-b")),
            (stamped, .stampedField),
            (laneless, .badBody("a body needs a valid kind and a lane")),
        ]
        for (sent, error) in cases {
            #expect(await runtime.send(sent, to: "node-b") == MeshSendOutcome(refusing: error))
        }
        #expect(await runtime.send(body, to: "node-b") != .accepted)
        #expect(await fixture.main?.published == 0)
        await runtime.stop()
    }
}
