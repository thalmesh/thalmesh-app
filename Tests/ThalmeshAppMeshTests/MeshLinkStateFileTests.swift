import Foundation
import Testing
import ThalmeshAppCore
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// The saved link state: its version, a damaged file, the permission cards' reason, and saving after each
/// message that changed something.
@Suite(.timeLimit(.minutes(1))) final class MeshLinkStateFileTests {
    let base = FileManager.default.temporaryDirectory.appendingPathComponent("link-state-" + UUID().uuidString)
    let fixture = MeshLinkFixture()

    deinit {
        try? FileManager.default.removeItem(at: base)
    }

    var folder: ScopeFolder {
        ScopeFolder(base: base, scope: "scope-a")
    }

    var file: MeshLinkStateFile {
        MeshLinkStateFile(folder: folder)
    }

    /// The fixture's link after a snapshot from "node-b" with one tab.
    func snapshotted() async throws -> MeshLinkState {
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        return await fixture.link.saved()
    }

    @Test func aMissingOrDamagedFileGivesAnEmptyState() throws {
        #expect(file.load() == MeshLinkState())
        try folder.write(Data("{not json".utf8), to: MeshLinkStateFile.name)
        #expect(file.load() == MeshLinkState())
    }

    @Test func onlyAStateOfThisVersionIsRestored() async throws {
        var state = try await snapshotted()
        try file.save(state)
        #expect(file.load() == state)
        #expect(file.load().version == MeshLinkState.currentVersion)
        state.version = MeshLinkState.currentVersion + 1
        try file.save(state)
        #expect(file.load() == MeshLinkState())
    }

    @Test func theLinkSavesAfterEachMessageThatChangedIt() async throws {
        let file = file
        let saves = Saves()
        await fixture.link.observeChanges { state in
            try? file.save(state)
            saves.add()
        }
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Juniper", "")])
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        // The link saves right after it told its listeners.
        #expect(await eventually { saves.count == 1 })
        #expect(file.load().chatsByNode["node-b"]?.map(\.title) == ["Juniper"])
        fixture.session.push(FakeMeshSession.body(
            TMKinds.stateSnapshot, from: "node-b", payload: try TMAppStateSnapshot.with { $0.heartbeat = true }.serializedData()))
        fixture.session.push(FakeMeshSession.body(
            TMKinds.dmSend, from: "node-b", tab: "t1", payload: try TMAppDmSend.with { $0.text = "Done." }.serializedData()))
        _ = await next(&events, where: \.isLine)
        #expect(await eventually { saves.count == 2 })
        try await fixture.link.send(OutgoingLine(chat: fixture.chat("node-b", "t1"), text: "Thanks"))
        #expect(saves.count == 3)
        #expect(file.load().history.lines[fixture.chat("node-b", "t1")]?.map(\.plainText) == ["Done.", "Thanks"])
    }

    @Test func aRestoredPermissionCardGetsTheLinksOwnReason() async throws {
        var state = MeshLinkState()
        state.cards.open(PermissionRequest(
            id: "p-1",
            chat: fixture.chat("node-b", "t1"),
            asker: "Juniper",
            title: "Juniper asks for a permission",
            what: "deploy",
            place: "",
            outside: false,
            choices: [.once],
            openedAt: Date(timeIntervalSince1970: 1_700_000_000),
            unavailableReason: nil))
        let link = MeshHostLink(session: FakeMeshSession(), scope: MeshLinkFixture.scope, restoring: state)
        var events = await link.events().makeAsyncIterator()
        let opened = await next(&events) { if case .permissionOpened = $0 { true } else { false } }
        guard case .permissionOpened(let request) = opened else {
            Issue.record("no permission card")
            return
        }
        #expect(request.unavailableReason == MeshHostLink.answerNotice)
        #expect(await link.saved().cards.openPermissions.first?.unavailableReason == MeshHostLink.answerNotice)
    }
}

/// How often the link saved.
final class Saves: @unchecked Sendable {
    private let lock = NSLock()
    private var value = 0

    var count: Int {
        lock.withLock { value }
    }

    func add() {
        lock.withLock { value += 1 }
    }
}
