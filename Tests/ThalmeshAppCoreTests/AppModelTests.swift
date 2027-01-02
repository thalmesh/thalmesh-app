import Foundation
import Testing
@testable import ThalmeshAppCore

@MainActor @Suite struct AppModelTests {
    func connected() async -> (AppModel, DemoHost) {
        let model = AppModel(cache: MemoryLineCache())
        let host = DemoHost(replyDelay: .milliseconds(1))
        model.connect(host, summary: HostSummary(id: host.id, name: "Demo", detail: "in the app", state: .connecting))
        await waitUntil { model.sections.ordered.count == 5 && model.permissions.count == 1 }
        return (model, host)
    }

    @Test func listsTheHostsChatsInOrder() async {
        let (model, _) = await connected()
        #expect(model.sections.ordered.map(\.title) == ["Assistant", "Linden", "Tern", "Quill", "Marlow"])
        #expect(model.onlineHosts == 1)
    }

    @Test func answeringRemovesTheCardAndTheWait() async {
        let (model, host) = await connected()
        let chat = ChatID(host: host.id, session: "linden")
        let refusal = await model.answer(QuestionAnswer(question: "q-linden", chat: chat, picks: [1: [1]]))
        #expect(refusal == nil)
        #expect(model.questions[chat]?.isEmpty ?? true)
        await waitUntil { model.sections.waiting.count == 1 }
        #expect(model.sections.waiting.map(\.title) == ["Tern"])
    }

    @Test func aSecondAnswerIsRefusedWithAReason() async {
        let (model, host) = await connected()
        let chat = ChatID(host: host.id, session: "tern")
        #expect(await model.decide(PermissionDecision(request: "p-tern", chat: chat, allow: nil)) == nil)
        let refusal = await model.decide(PermissionDecision(request: "p-tern", chat: chat, allow: .once))
        #expect(refusal == "This was already answered.")
    }

    @Test func linesReachTheFeedWhileTheChatIsClosed() async throws {
        let (model, host) = await connected()
        let chat = ChatID(host: host.id, session: "quill")
        let feed = model.feed(chat)
        let link = try #require(model.link(for: chat))
        await feed.send("thanks", using: link)
        await waitUntil { feed.lines.contains { $0.author == .them } }
        #expect(feed.lines.last?.author == .them)
        #expect(model.feed(chat) === feed)
    }

    @Test func aRemovedHostLeavesNoLinesBehind() async throws {
        let (model, host) = await connected()
        let chat = ChatID(host: host.id, session: "quill")
        let feed = model.feed(chat)
        await feed.send("thanks", using: try #require(model.link(for: chat)))
        await waitUntil { feed.lines.contains { $0.author == .them } }
        model.remove(host.id)
        #expect(model.sections.ordered.isEmpty)
        #expect(model.feed(chat).lines.isEmpty)
    }

    @Test func disconnectDropsTheHost() async {
        let (model, host) = await connected()
        model.disconnect(host.id)
        #expect(model.sections.ordered.isEmpty)
        #expect(model.questions.isEmpty)
    }
}
