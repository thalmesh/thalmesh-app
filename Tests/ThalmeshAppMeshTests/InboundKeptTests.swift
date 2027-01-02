import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshClient
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// A delivered body counts as taken only once the link saved what it changed.
@Suite(.timeLimit(.minutes(1))) struct InboundKeptTests {
    struct SaveFailed: Error {}

    private let delivery = Delivery(scope: "scope-a", body: TMBody(), signerNode: "node-b")

    /// Whether the link settles a tab list as kept when saving it does `save`.
    private func kept(save: @escaping @Sendable (MeshLinkState) throws -> Void) async throws -> Bool {
        let fixture = MeshLinkFixture()
        await fixture.link.observeChanges(save)
        _ = await fixture.link.events()
        var snapshot = TMAppStateSnapshot()
        snapshot.tabs = [TMAppSnapshotTab.with { $0.id = "t1" }]
        let body = FakeMeshSession.body(TMKinds.stateSnapshot, from: "node-b", payload: try snapshot.serializedData())
        let (results, result) = AsyncStream.makeStream(of: Bool.self)
        fixture.session.push(body) { result.yield($0) }
        var iterator = results.makeAsyncIterator()
        return try #require(await iterator.next())
    }

    @Test func aBodyIsKeptOnceSaved() async throws {
        #expect(try await kept(save: { _ in }))
    }

    @Test func aBodyIsNotKeptWhenTheSaveFails() async throws {
        #expect(try await kept(save: { _ in throw SaveFailed() }) == false)
    }

    @Test func aReplayedBodyIsNotAppliedOverNewerState() async throws {
        let first = MeshLinkFixture()
        await first.link.observeChanges { _ in throw SaveFailed() }
        _ = await first.link.events()
        var opened = TMAppQuestionOpened()
        opened.tab = "t1"
        opened.toolUseID = "q1"
        let open = FakeMeshSession.body(TMKinds.questionOpened, from: "node-b", payload: try opened.serializedData())
        var settled = TMAppQuestionSettled()
        settled.tab = "t1"
        settled.toolUseID = "q1"
        let close = FakeMeshSession.body(TMKinds.questionSettled, from: "node-b", payload: try settled.serializedData())
        let (results, result) = AsyncStream.makeStream(of: Bool.self)
        var iterator = results.makeAsyncIterator()
        first.session.push(open) { result.yield($0) }
        _ = await iterator.next()
        first.session.push(close) { result.yield($0) }
        _ = await iterator.next()
        let saved = await first.link.saved()

        let second = MeshLinkFixture()
        let restored = MeshHostLink(session: second.session, scope: MeshLinkFixture.scope, restoring: saved)
        _ = await restored.events()
        second.session.push(open) { result.yield($0) }
        #expect(await iterator.next() == true)
        #expect(await restored.saved() == saved)
    }

    @Test func theSinkReturnsOnceKeptAndThrowsOtherwise() async throws {
        let (stream, continuation) = AsyncStream.makeStream(of: InboundBody.self)
        let sink = InboundSink(continuation: continuation)
        let answers = Task {
            var answer = true
            for await arrived in stream {
                arrived.settle(answer)
                answer = false
            }
        }
        try await sink.deliver(delivery)
        await #expect(throws: InboundSink.NotKept.self) { try await sink.deliver(delivery) }
        answers.cancel()
    }

    @Test func closingFailsWhatStillWaits() async {
        let (stream, continuation) = AsyncStream.makeStream(of: InboundBody.self)
        let sink = InboundSink(continuation: continuation)
        let close = Task {
            for await _ in stream {
                sink.close()
                break
            }
        }
        await #expect(throws: InboundSink.NotKept.self) { try await sink.deliver(delivery) }
        await #expect(throws: InboundSink.NotKept.self) { try await sink.deliver(delivery) }
        close.cancel()
    }
}
