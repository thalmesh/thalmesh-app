import Foundation
import Testing
@testable import ThalmeshAppCore

@Suite struct DemoHostTests {
    @Test func pagesNewestFirstWithOlderFlag() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let juniper = ChatID(host: host.id, session: "juniper")
        let newest = try await host.lines(in: juniper, before: nil, limit: 2)
        #expect(newest.lines.map(\.id.rawValue) == ["juniper-2", "juniper-3"])
        #expect(newest.hasOlder)
        let older = try await host.lines(in: juniper, before: newest.lines.first?.id, limit: 2)
        #expect(older.lines.map(\.id.rawValue) == ["juniper-1"])
        #expect(!older.hasOlder)
    }

    @Test func sendServesTheSameIdThenReplies() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let chat = ChatID(host: host.id, session: "quill")
        var events = host.events().makeAsyncIterator()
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

    @Test func answeringSettlesOnce() async throws {
        let host = DemoHost(replyDelay: .milliseconds(1))
        let chat = ChatID(host: host.id, session: "juniper")
        try await host.answer(QuestionAnswer(question: "q-juniper", chat: chat, picks: [1: [1]]))
        await #expect(throws: SendError.self) {
            try await host.answer(QuestionAnswer(question: "q-juniper", chat: chat))
        }
    }

    @Test func sendToUnknownChatIsRefused() async {
        let host = DemoHost(replyDelay: .milliseconds(1))
        await #expect(throws: SendError.self) {
            try await host.send(OutgoingLine(chat: ChatID(host: host.id, session: "gone"), text: "hi"))
        }
    }
}
