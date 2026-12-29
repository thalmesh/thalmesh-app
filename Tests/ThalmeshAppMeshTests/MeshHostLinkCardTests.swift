import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// Cards across nodes and snapshots: who may settle what, and what a snapshot settles.
@Suite(.timeLimit(.minutes(1))) struct MeshHostLinkCardTests {
    let fixture = MeshLinkFixture()

    func settledQ1(from node: String, tab: String) throws {
        try fixture.push(TMKinds.questionSettled, from: node, TMAppQuestionSettled.with {
            $0.tab = tab
            $0.toolUseID = "q-1"
        })
    }

    @Test func twoNodesWithTheSameIdKeepTheirOwnCards() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        try fixture.snapshot(from: "node-c", [("t1", "Tern", "")])
        try fixture.question(from: "node-b", tab: "t1", id: "q-1")
        try fixture.question(from: "node-c", tab: "t1", id: "q-1")
        try settledQ1(from: "node-c", tab: "t1")
        let settled = await next(&events, where: \.isSettled)
        #expect(settled == .settled(id: "q-1", chat: fixture.chat("node-c", "t1")))
        let chats = await nextChats(&events)
        #expect(chats?.map(\.waiting) == [.question(count: 1), nil])
    }

    @Test func aSettleFromAnotherNodeOrTabIsIgnored() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        try fixture.question(from: "node-b", tab: "t1", id: "q-1")
        try settledQ1(from: "node-c", tab: "t1")
        try settledQ1(from: "node-b", tab: "t2")
        try settledQ1(from: "node-b", tab: "t1")
        let settled = await next(&events, where: \.isSettled)
        #expect(settled == .settled(id: "q-1", chat: fixture.chat("node-b", "t1")))
    }

    @Test func aSnapshotSettlesTheCardsOfChatsNotInIt() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", ""), ("t2", "Tern", "")])
        try fixture.question(from: "node-b", tab: "t2", id: "q-1")
        try fixture.question(from: "node-b", tab: "t9", id: "q-2")
        try fixture.question(from: "node-c", tab: "t1", id: "q-3")
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        var settled: Set<HostEvent> = []
        while settled.count < 2, let event = await next(&events, where: \.isSettled) {
            settled.insert(event)
        }
        #expect(settled == [
            .settled(id: "q-1", chat: fixture.chat("node-b", "t2")),
            .settled(id: "q-2", chat: fixture.chat("node-b", "t9")),
        ])
        let cards = await fixture.link.saved().cards
        #expect(cards.openQuestions.map(\.id) == ["q-3"])
    }

    @Test func aWithheldTabListKeepsTheChats() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        try fixture.push(TMKinds.stateSnapshot, from: "node-b", TMAppStateSnapshot.with { $0.tabCount = 3 })
        try fixture.snapshot(from: "node-c", [("t5", "Marlow", "")])
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        #expect(await nextChats(&events)?.map(\.title) == ["Juniper", "Marlow"])
    }

    @Test func aWithheldQuestionWaitsOnTheHostsCount() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        try fixture.question(from: "node-b", tab: "t1", id: "q-1", withheld: 3)
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        #expect(await nextChats(&events)?.first?.waiting == .question(count: 3))
    }

    @Test func aMeshPermissionCardSaysItCannotBeDecided() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.question(from: "node-b", tab: "t1", id: "p-1", grant: TMAppGrantPreview.with { $0.may = true })
        guard case .permissionOpened(let request) = await next(&events, where: { if case .permissionOpened = $0 { true } else { false } }) else {
            Issue.record("no permission")
            return
        }
        #expect(request.unavailableReason == MeshHostLink.answerNotice)
    }
}
