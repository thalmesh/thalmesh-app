import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// What arrives from the mesh: snapshots, questions, grant previews and direct messages.
@Suite(.timeLimit(.minutes(1))) struct MeshHostLinkInboundTests {
    let fixture = MeshLinkFixture()

    @Test func startsConnectingWithNoChats() async {
        var events = await fixture.link.events().makeAsyncIterator()
        #expect(await events.next() == .state(.connecting))
        #expect(await events.next() == .chats([]))
    }

    @Test func snapshotsAddRenameAndRemoveChats() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        _ = await nextChats(&events)
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "Fixing the build"), ("t2", "Tern", "")])
        let first = await nextChats(&events)
        #expect(first?.map(\.id) == [fixture.chat("node-b", "t1"), fixture.chat("node-b", "t2")])
        #expect(first?.first?.title == "Juniper")
        #expect(first?.first?.preview == "Fixing the build")
        #expect(first?.first?.status == .working)

        try fixture.snapshot(from: "node-a", [("t9", "Quill", "")])
        try fixture.snapshot(from: "node-b", [("t1", "Juniper Two", "Done")])
        _ = await nextChats(&events)
        let renamed = await nextChats(&events)
        #expect(renamed?.map(\.title) == ["Quill", "Juniper Two"])
    }

    @Test func aHeartbeatKeepsTheChats() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        _ = await nextChats(&events)
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        _ = await nextChats(&events)
        try fixture.push(TMKinds.stateSnapshot, from: "node-b", TMAppStateSnapshot.with { $0.heartbeat = true })
        try fixture.snapshot(from: "node-c", [("t5", "Marlow", "")])
        #expect(await nextChats(&events)?.map(\.title) == ["Juniper", "Marlow"])
    }

    @Test func questionsOpenAndSettleOnTheirChat() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        try fixture.question(from: "node-b", tab: "t1", id: "q-1")
        guard case .questionOpened(let question) = await next(&events, where: { if case .questionOpened = $0 { true } else { false } }) else {
            Issue.record("no question")
            return
        }
        #expect(question.id == "q-1")
        #expect(question.chat == fixture.chat("node-b", "t1"))
        #expect(question.items.first?.options.first?.label == "Yes")
        #expect(await nextChats(&events)?.first?.waiting == .question(count: 1))

        try fixture.push(TMKinds.questionSettled, from: "node-b", TMAppQuestionSettled.with {
            $0.tab = "t1"
            $0.toolUseID = "q-1"
        })
        let settled = await next(&events, where: { if case .settled = $0 { true } else { false } })
        #expect(settled == .settled(id: "q-1", chat: fixture.chat("node-b", "t1")))
        #expect(await nextChats(&events)?.first?.waiting == nil)
    }

    @Test func aGrantPreviewOpensAPermissionCard() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        let grant = TMAppGrantPreview.with {
            $0.may = true
            $0.options = [TMAppGrantOption.with {
                $0.n = 1
                $0.option = 1
                $0.outside = true
                $0.grants = [TMAppGrantSpec.with {
                    $0.grantScope = "write"
                    $0.repo = "example-repo"
                    $0.target = "deploy.sh"
                }]
            }]
        }
        try fixture.question(from: "node-b", tab: "t1", id: "p-1", grant: grant)
        guard case .permissionOpened(let request) = await next(&events, where: { if case .permissionOpened = $0 { true } else { false } }) else {
            Issue.record("no permission")
            return
        }
        #expect(request.id == "p-1")
        #expect(request.what == "deploy.sh")
        #expect(request.place == "example-repo")
        #expect(request.outside)
        #expect(request.choices == [.once])
    }

    @Test func aDirectMessageBecomesALineInItsTabsChat() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.push(TMKinds.dmSend, from: "node-b", tab: "t1", TMAppDmSend.with { $0.text = "Build is green." })
        guard case .line(let line) = await next(&events, where: { if case .line = $0 { true } else { false } }) else {
            Issue.record("no line")
            return
        }
        #expect(line.chat == fixture.chat("node-b", "t1"))
        #expect(line.author == .them)
        #expect(line.plainText == "Build is green.")
        let page = try await fixture.link.lines(in: line.chat, before: nil, limit: 10)
        #expect(page.lines == [line])
    }

    @Test func malformedAndUnknownMessagesAreIgnored() async throws {
        var events = await fixture.link.events().makeAsyncIterator()
        _ = await nextChats(&events)
        fixture.session.push(FakeMeshSession.body(TMKinds.stateSnapshot, from: "node-b", payload: Data([0xFF, 0xFF, 0xFF])))
        fixture.session.push(FakeMeshSession.body("other.kind", from: "node-b", payload: Data([1, 2, 3])))
        try fixture.push(TMKinds.dmSend, from: "node-b", TMAppDmSend.with { $0.text = "no tab" })
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        let next = await events.next()
        #expect(next == .chats([ChatSummary(
            id: fixture.chat("node-b", "t1"), title: "Juniper", status: .working)]))
    }
}
