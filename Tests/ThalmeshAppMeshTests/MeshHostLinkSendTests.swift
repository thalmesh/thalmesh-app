import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// What the link sends: the user's lines as `tab.say`, nothing for answers, and the session's state.
@Suite(.timeLimit(.minutes(1))) struct MeshHostLinkSendTests {
    let fixture = MeshLinkFixture()

    /// A link that knows chat node-b/t1.
    func withChat() async throws -> AsyncStream<HostEvent>.Iterator {
        var events = await fixture.link.events().makeAsyncIterator()
        _ = await nextChats(&events)
        try fixture.snapshot(from: "node-b", [("t1", "Linden", "")])
        _ = await nextChats(&events)
        return events
    }

    @Test func aLineGoesOutAsTabSayToItsNodeWithOneWriteIdAcrossARetry() async throws {
        _ = try await withChat()
        let line = OutgoingLine(chat: fixture.chat("node-b", "t1"), text: "Go ahead")
        await fixture.session.setOutcomes([.refused("No key to seal to yet.")])
        await #expect(throws: SendError.refused("No key to seal to yet.")) {
            try await fixture.link.send(line)
        }
        try await fixture.link.send(line)
        try await fixture.link.send(line)

        let sent = await fixture.session.sent
        #expect(sent.count == 2)
        #expect(sent.map(\.node) == ["node-b", "node-b"])
        // The outbox gets the line's id as its key, so a try after a kill sends no second message.
        #expect(await fixture.session.keys == [line.id.rawValue, line.id.rawValue])
        #expect(sent.map(\.body.originID) == [line.id.rawValue, line.id.rawValue])
        let body = try #require(sent.last?.body)
        #expect(body.kind == TMKinds.tabSay)
        #expect(body.lane == MeshMapping.lane(node: "node-b", tab: "t1"))
        let say = try TMAppTabSay(serializedBytes: body.payload)
        #expect(say.tabID == "t1")
        #expect(say.text == "Go ahead")
        let page = try await fixture.link.lines(in: line.chat, before: nil, limit: 5)
        #expect(page.lines.map(\.delivery) == [.sent])
    }

    @Test func eachChatHasItsOwnValidLane() {
        let lanes = [("node-b", "t1"), ("node-c", "t1"), ("node-b", "t2")].map { MeshMapping.lane(node: $0.0, tab: $0.1) }
        #expect(Set(lanes).count == 3)
        #expect(lanes.allSatisfy { $0.count <= 32 && $0.wholeMatch(of: /[a-z0-9][a-z0-9-]*/) != nil })
    }

    @MainActor @Test func anOutboxRefusalFailsTheLine() async throws {
        _ = try await withChat()
        await fixture.session.setOutcomes([.refused("This node left the scope.")])
        let feed = ChatFeed(chat: fixture.chat("node-b", "t1"), cache: MemoryLineCache())
        await feed.send("Hello", using: fixture.link)
        #expect(feed.lines.map(\.delivery) == [.failed(reason: "This node left the scope.")])
    }

    @Test func aChatTheHostDoesNotKnowIsRefusedWithoutSending() async throws {
        _ = try await withChat()
        let line = OutgoingLine(chat: fixture.chat("node-b", "gone"), text: "Hello")
        await #expect(throws: SendError.refused("This chat has ended.")) {
            try await fixture.link.send(line)
        }
        #expect(await fixture.session.sent.isEmpty)
    }

    @Test func answeringAndDecidingSayNotYetAndSendNothing() async throws {
        _ = try await withChat()
        let chat = fixture.chat("node-b", "t1")
        let notice = SendError.unavailable(MeshHostLink.answerNotice)
        await #expect(throws: notice) {
            try await fixture.link.answer(QuestionAnswer(question: "q-1", chat: chat, picks: [1: [1]]))
        }
        await #expect(throws: notice) {
            try await fixture.link.decide(PermissionDecision(request: "p-1", chat: chat, allow: .once))
        }
        #expect(await fixture.session.sent.isEmpty)
    }

    @MainActor @Test func theCardStaysAndShowsTheNotice() async throws {
        let model = AppModel(cache: MemoryLineCache())
        model.connect(fixture.link, summary: HostSummary(id: fixture.host, name: "Home", detail: "", state: .connecting))
        try fixture.question(from: "node-b", tab: "t1", id: "q-1")
        let chat = fixture.chat("node-b", "t1")
        while model.questions[chat]?.isEmpty ?? true {
            try await Task.sleep(for: .milliseconds(2))
        }
        let notice = await model.answer(QuestionAnswer(question: "q-1", chat: chat, picks: [1: [1]]))
        #expect(notice == MeshHostLink.answerNotice)
        #expect(model.questions[chat]?.map(\.id) == ["q-1"])
    }

    @Test func theSessionStateBecomesTheHostState() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        let since = Date(timeIntervalSince1970: 1_700_000_000)
        fixture.session.push(.connected)
        fixture.session.push(.offline(since: since))
        fixture.session.push(.connecting)
        var states: [HostEvent] = []
        while states.count < 4, let event = await next(&events, where: { if case .state = $0 { true } else { false } }) {
            states.append(event)
        }
        #expect(states == [
            .state(.connecting), .state(.online(roundTripMs: nil)), .state(.offline(since: since)), .state(.connecting),
        ])
    }
}
