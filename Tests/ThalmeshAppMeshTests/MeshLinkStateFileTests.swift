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
        try fixture.snapshot(from: "node-b", [("t1", "Linden", "")])
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        return await fixture.link.saved()
    }

    @Test func aMissingOrDamagedFileGivesAnEmptyState() throws {
        #expect(try file.load() == MeshLinkState())
        try folder.write(Data("{not json".utf8), to: MeshLinkStateFile.name)
        #expect(try file.load() == MeshLinkState())
    }

    /// What the copies kept aside hold.
    func aside() throws -> [Data] {
        try FileManager.default.contentsOfDirectory(atPath: folder.url.path)
            .filter { $0.hasPrefix(MeshLinkStateFile.asidePrefix) }
            .map { try Data(contentsOf: folder.file($0)) }
    }

    @Test func aFileThatCannotBeUsedIsKeptAsideBeforeTheNextSave() throws {
        let damaged = Data("{not json".utf8)
        try folder.write(damaged, to: MeshLinkStateFile.name)
        _ = try file.load()
        try file.save(MeshLinkState())
        #expect(try aside() == [damaged])
        let second = Data("[still not".utf8)
        try folder.write(second, to: MeshLinkStateFile.name)
        _ = try file.load()
        #expect(Set(try aside()) == [damaged, second])
    }

    @Test func aFileThatCannotBeReadIsAnErrorNotAnEmptyState() throws {
        try folder.prepare()
        try FileManager.default.createDirectory(at: folder.file(MeshLinkStateFile.name), withIntermediateDirectories: true)
        #expect(throws: (any Error).self) { try file.load() }
    }

    @Test func onlyAStateOfThisVersionIsRestored() async throws {
        var state = try await snapshotted()
        try file.save(state)
        #expect(try file.load() == state)
        #expect(try file.load().version == MeshLinkState.currentVersion)
        state.version = MeshLinkState.currentVersion + 1
        try file.save(state)
        #expect(try file.load() == MeshLinkState())
    }

    @Test func theLinkSavesAfterEachMessageThatChangedIt() async throws {
        let file = file
        let saves = Saves()
        await fixture.link.observeChanges { state in
            try? file.save(state)
            saves.add()
        }
        var events = await fixture.link.events().makeAsyncIterator()
        try fixture.snapshot(from: "node-b", [("t1", "Linden", "")])
        _ = await nextChats(&events)
        _ = await nextChats(&events)
        // The link saves right after it told its listeners.
        #expect(await eventually { saves.count == 1 })
        #expect(try file.load().chatsByNode["node-b"]?.map(\.title) == ["Linden"])
        fixture.session.push(FakeMeshSession.body(
            TMKinds.stateSnapshot, from: "node-b", payload: try TMAppStateSnapshot.with { $0.heartbeat = true }.serializedData()))
        fixture.session.push(FakeMeshSession.body(
            TMKinds.dmSend, from: "node-b", tab: "t1", payload: try TMAppDmSend.with { $0.text = "Done." }.serializedData()))
        _ = await next(&events, where: \.isLine)
        #expect(await eventually { saves.count == 2 })
        try await fixture.link.send(OutgoingLine(chat: fixture.chat("node-b", "t1"), text: "Thanks"))
        // Once before the outbox gets the line, once after it took it.
        #expect(saves.count == 4)
        #expect(try file.load().history.lines[fixture.chat("node-b", "t1")]?.map(\.plainText) == ["Done.", "Thanks"])
    }

    @Test func aRestoredPermissionCardGetsTheLinksOwnReason() async throws {
        var state = MeshLinkState()
        state.cards.open(PermissionRequest(
            id: "p-1",
            chat: fixture.chat("node-b", "t1"),
            asker: "Linden",
            title: "Linden asks for a permission",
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
