import Foundation
import Testing
import ThalmeshAppCore
@testable import ThalmeshAppMesh

/// The app is killed while a line is on its way to the outbox: the message may still go out, so the chat keeps it.
@Suite(.timeLimit(.minutes(1))) struct MeshHostLinkKillTests {
    /// What the link saved last, as the file on disk would have it.
    actor Disk {
        private(set) var state = MeshLinkState()

        func write(_ state: MeshLinkState) {
            self.state = state
        }
    }

    let fixture = MeshLinkFixture()
    let line = OutgoingLine(chat: ChatID(host: HostID("scope-a"), session: "node-b/t1"), text: "Go ahead")

    /// Sends the line and returns what the link knew while the outbox had not answered yet.
    func savedDuringTheSend(_ outcome: MeshSendOutcome) async throws -> MeshLinkState {
        var events = await fixture.link.events().makeAsyncIterator()
        _ = await nextChats(&events)
        try fixture.snapshot(from: "node-b", [("t1", "Linden", "")])
        _ = await nextChats(&events)
        let disk = Disk()
        let link = fixture.link
        await fixture.session.setOutcomes([outcome])
        await fixture.session.setOnSend { await disk.write(await link.saved()) }
        try? await link.send(line)
        return await disk.state
    }

    func deliveries(_ link: MeshHostLink) async throws -> [Delivery] {
        try await link.lines(in: line.chat, before: nil, limit: 5).lines.map(\.delivery)
    }

    @Test func theLineIsThereAfterTheRestartAndGoesOutAgainUnderItsID() async throws {
        let state = try await savedDuringTheSend(.accepted)
        let session = FakeMeshSession()
        let restored = MeshHostLink(session: session, scope: MeshLinkFixture.scope, restoring: state)
        #expect(try await deliveries(restored) == [.unsure])
        try await restored.send(line)
        #expect(await session.sent.map(\.body.originID) == [line.id.rawValue])
        #expect(try await deliveries(restored) == [.sent])
    }

    @Test func aRefusedLineIsNotKept() async throws {
        _ = try await savedDuringTheSend(.refused("No key to seal to yet."))
        #expect(try await deliveries(fixture.link).isEmpty)
    }

    @Test func aRefusedRetryKeepsTheLineThatMayHaveArrived() async throws {
        let state = try await savedDuringTheSend(.accepted)
        let session = FakeMeshSession()
        let restored = MeshHostLink(session: session, scope: MeshLinkFixture.scope, restoring: state)
        try await restored.send(OutgoingLine(chat: line.chat, text: "Later"))
        await session.setOutcomes([.refused("No key to seal to yet.")])
        await #expect(throws: SendError.refused("No key to seal to yet.")) {
            try await restored.send(line)
        }
        #expect(try await deliveries(restored) == [.unsure, .sent])
    }

    @MainActor @Test func theUserCanSendItAgainOrTakeItOffTheScreen() async throws {
        let state = try await savedDuringTheSend(.accepted)
        let session = FakeMeshSession()
        let restored = MeshHostLink(session: session, scope: MeshLinkFixture.scope, restoring: state)
        let gone = ChatFeed(chat: line.chat, cache: MemoryLineCache())
        await gone.readNewest(using: restored)
        gone.discard(line.id)
        await gone.readNewest(using: restored)
        #expect(gone.lines.isEmpty)

        let feed = ChatFeed(chat: line.chat, cache: MemoryLineCache())
        await feed.readNewest(using: restored)
        #expect(feed.lines.map(\.delivery) == [.unsure])
        await feed.retry(line.id, using: restored)
        #expect(feed.lines.map(\.delivery) == [.sent])
        #expect(await session.sent.map(\.body.originID) == [line.id.rawValue])
    }
}
