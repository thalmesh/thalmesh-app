import Foundation
import Testing
@testable import ThalmeshAppCore

@Suite struct DemoHostTests {
    let linden = ChatID(host: HostID("demo"), session: "linden")

    @Test func pagesNewestFirstWithOlderFlag() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let newest = try await host.lines(in: linden, before: nil, limit: 2)
        #expect(newest.lines.map(\.id.rawValue) == ["linden-2", "linden-3"])
        #expect(newest.hasOlder)
        let older = try await host.lines(in: linden, before: newest.lines.first?.id, limit: 2)
        #expect(older.lines.map(\.id.rawValue) == ["linden-1"])
        #expect(!older.hasOlder)
    }

    @Test func anUnknownCursorGivesAnEmptyPage() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let page = try await host.lines(in: linden, before: LineID("gone"), limit: 5)
        #expect(page.lines.isEmpty)
        #expect(!page.hasOlder)
        let one = try await host.lines(in: linden, before: nil, limit: 0)
        #expect(one.lines.count == 1)
    }

    @Test func theSnapshotComesFirstInOrder() async {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let events = await host.events()
        var first: [HostEvent] = []
        for await event in events.prefix(4) {
            first.append(event)
        }
        guard first.count == 4, case .state = first[0], case .chats = first[1], case .questionOpened = first[2],
              case .permissionOpened = first[3]
        else {
            Issue.record("unexpected snapshot: \(first)")
            return
        }
    }

    @Test(.timeLimit(.minutes(1))) func sendServesTheSameIdThenReplies() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let chat = ChatID(host: host.id, session: "quill")
        var events = await host.events().makeAsyncIterator()
        let line = OutgoingLine(chat: chat, text: "Thanks")
        try await host.send(line)
        var served: ChatLine?
        var reply: ChatLine?
        while reply == nil, let event = await events.next() {
            guard case .line(let got) = event else {
                continue
            }
            if got.id == line.id {
                served = got
            } else if got.author == .them {
                reply = got
            }
        }
        #expect(served?.delivery == .served)
        #expect(served?.author == .me)
        #expect(reply?.chat == chat)
    }

    @Test func sendingTheSameLineTwiceAppliesItOnce() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let chat = ChatID(host: host.id, session: "quill")
        let line = OutgoingLine(chat: chat, text: "Once")
        try await host.send(line)
        try await host.send(line)
        // Both replies come after a short delay; a slow machine gets up to two seconds.
        var page = try await host.lines(in: chat, before: nil, limit: 50)
        for _ in 0..<200 where page.lines.filter({ $0.author == .them }).count < 2 {
            try await Task.sleep(for: .milliseconds(10))
            page = try await host.lines(in: chat, before: nil, limit: 50)
        }
        #expect(page.lines.filter { $0.id == line.id }.count == 1)
        #expect(page.lines.filter { $0.author == .them }.count == 2)
    }

    @Test func answeringSettlesOnce() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        try await host.answer(QuestionAnswer(question: "q-linden", chat: linden, picks: [1: [1]]))
        await #expect(throws: SendError.self) {
            try await host.answer(QuestionAnswer(question: "q-linden", chat: linden))
        }
    }

    @Test func anAnswerForAnotherChatIsRefused() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let quill = ChatID(host: host.id, session: "quill")
        await #expect(throws: SendError.self) {
            try await host.answer(QuestionAnswer(question: "q-linden", chat: quill))
        }
        try await host.answer(QuestionAnswer(question: "q-linden", chat: linden))
    }

    @Test func decidingSettlesThePermission() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let tern = ChatID(host: host.id, session: "tern")
        var events = await host.events().makeAsyncIterator()
        try await host.decide(PermissionDecision(request: "p-tern", chat: tern, allow: .once))
        var settled = false
        while !settled, let event = await events.next() {
            if case .settled(let id, let chat) = event {
                settled = id == "p-tern" && chat == tern
            }
        }
        #expect(settled)
    }

    @Test func sendToUnknownChatIsRefused() async {
        let host = DemoHost(replyDelay: .milliseconds(1))
        await #expect(throws: SendError.self) {
            try await host.send(OutgoingLine(chat: ChatID(host: host.id, session: "gone"), text: "hi"))
        }
    }
}
