import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// What the link keeps: its saved state across a restart, its lines, and its end.
@Suite(.timeLimit(.minutes(1))) struct MeshHostLinkStateTests {
    let fixture = MeshLinkFixture()

    func dm(_ text: String, of: String = "", origin: String = "") throws {
        var body = FakeMeshSession.body(
            TMKinds.dmSend, from: "node-b", tab: "t1",
            payload: try TMAppDmSend.with { $0.text = text; $0.of = of }.serializedData())
        body.originID = origin
        fixture.session.push(body)
    }

    @Test func aLinkStartedFromTheSavedStateHasTheChatsCardsAndLines() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        try fixture.question(from: "node-b", tab: "t1", id: "q-1")
        try dm("Build is green.")
        _ = await next(&events, where: \.isLine)
        try await fixture.link.send(OutgoingLine(chat: fixture.chat("node-b", "t1"), text: "Thanks"))
        await fixture.link.stop()

        let data = try JSONEncoder().encode(await fixture.link.saved())
        let state = try JSONDecoder().decode(MeshLinkState.self, from: data)
        let session = FakeMeshSession()
        let restored = MeshHostLink(session: session, scope: MeshLinkFixture.scope, restoring: state)
        var again = await restored.events().makeAsyncIterator()
        #expect(await again.next() == .state(.connecting))
        guard case .chats(let chats) = await again.next(), case .questionOpened(let question) = await again.next() else {
            Issue.record("no snapshot")
            return
        }
        #expect(chats.map(\.title) == ["Juniper"])
        #expect(chats.first?.waiting == .question(count: 1))
        #expect(question.id == "q-1")
        let chat = fixture.chat("node-b", "t1")
        let page = try await restored.lines(in: chat, before: nil, limit: 10)
        #expect(page.lines.map(\.plainText) == ["Build is green.", "Thanks"])
        try await restored.send(OutgoingLine(chat: chat, text: "More"))
        #expect(await session.sent.count == 1)
    }

    @Test func afterStopEveryStreamEnds() async throws {
        let old = await fixture.link.events()
        await fixture.link.stop()
        for await _ in old {}
        var count = 0
        for await _ in await fixture.link.events() {
            count += 1
        }
        #expect(count == 0)
    }

    @Test func anUpdateReplacesTheDirectMessageButNeverTheUsersLine() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        let mine = OutgoingLine(chat: fixture.chat("node-b", "t1"), text: "Mine")
        try await fixture.link.send(mine)
        try dm("Working on it", origin: "o-1")
        try dm("Done", of: "o-1")
        try dm("Overwritten", of: mine.id.rawValue)
        var lines: [ChatLine] = []
        while lines.count < 3, case .line(let line) = await next(&events, where: \.isLine) {
            lines.append(line)
        }
        let page = try await fixture.link.lines(in: mine.chat, before: nil, limit: 10)
        #expect(page.lines.map(\.plainText) == ["Mine", "Done", "Overwritten"])
        #expect(page.lines.first?.id == mine.id)
    }

    @Test func testTrafficIsDropped() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        _ = await nextChats(&events)
        var body = FakeMeshSession.body(
            TMKinds.stateSnapshot, from: "node-x",
            payload: try TMAppStateSnapshot.with { $0.tabs = [TMAppSnapshotTab.with { $0.id = "t" }] }.serializedData())
        body.test = true
        fixture.session.push(body)
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        #expect(await nextChats(&events)?.map(\.title) == ["Juniper"])
    }

    @Test func historyIsCappedAndDroppedWithItsChat() {
        let chat = fixture.chat("node-b", "t1")
        var history = MeshHistory()
        for n in 0..<(MeshHistory.cap + 5) {
            history.record(ChatLine(id: LineID("l\(n)"), chat: chat, author: .them, text: "\(n)", at: Date()))
        }
        #expect(history.lines[chat]?.count == MeshHistory.cap)
        #expect(history.lines[chat]?.first?.id == LineID("l5"))
        history.drop(chat)
        #expect(history.lines[chat] == nil)
    }
}
