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
