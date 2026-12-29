import Foundation
import Testing
import ThalmeshAppCore
@testable import ThalmeshAppMesh

/// The keeper of the per-scope meshes, over fake meshes: which are connected, stopped and deleted, what
/// suspending does, and what a scope that cannot be set up shows.
@MainActor
@Suite struct MeshLinksTests {
    private let log = CallLog()
    private let model = AppModel(cache: MemoryLineCache())
    private let paired = PairedScopes()

    private func keeper(
        failing: Set<String> = [],
        recovered: Set<String> = [],
        gate: MakeGate? = nil,
        slowSuspend: Bool = false
    ) -> MeshLinks {
        let maker = FakeMeshMaker(
            log: log, failing: failing, recovered: recovered, gate: gate, slowSuspend: slowSuspend)
        let paired = paired
        return MeshLinks(model: model, maker: maker, scopes: { paired.list })
    }

    @Test func connectsEveryPairedScopeAndStartsIt() async {
        paired.list = [scope("a"), scope("b")]
        await keeper().reconcile()
        #expect(model.hosts.keys.map(\.rawValue).sorted() == ["a", "b"])
        #expect(model.hosts[HostID("a")]?.name == "a")
        #expect(model.hosts[HostID("a")]?.detail == "hub.example.net:443")
        #expect(log.calls.filter { $0.hasPrefix("start") }.sorted() == ["start a", "start b"])
    }

    @Test func reconcilingAgainChangesNothing() async {
        paired.list = [scope("a")]
        let keeper = keeper()
        await keeper.reconcile()
        await keeper.reconcile()
        #expect(log.calls.filter { !$0.hasPrefix("sweep") } == ["make a", "start a"])
    }

    @Test func connectsANewScopeAndStopsAndDeletesARemovedOne() async {
        paired.list = [scope("a"), scope("b")]
        let keeper = keeper()
        await keeper.reconcile()
        paired.list = [scope("b"), scope("c")]
        await keeper.reconcile()
        #expect(model.hosts.keys.map(\.rawValue).sorted() == ["b", "c"])
        let calls = log.calls
        #expect(calls.contains("stop a"))
        #expect(calls.firstIndex(of: "stop a")! < calls.firstIndex(of: "files a")!)
        #expect(!calls.contains("stop b"))
        #expect(calls.filter { $0 == "make b" }.count == 1)
    }

    @Test func releaseStopsTheMeshBeforeItsFilesAreDeleted() async {
        paired.list = [scope("a")]
        let keeper = keeper()
        await keeper.reconcile()
        await keeper.release("a")
        #expect(Array(log.calls.suffix(2)) == ["stop a", "files a"])
        #expect(model.hosts.isEmpty)
    }

    @Test func removingAHostStopsItThenDeletesFilesThenKeys() async throws {
        let store = LoggingSecretStore(log: log)
        try PairedScopeStore(store: store).save(scope("a"))
        try store.set(Data([1]), for: SecretKeys.natsSeed("a"))
        paired.list = [scope("a")]
        let keeper = keeper()
        await keeper.reconcile()
        let service = MeshPairingService(
            store: store, pictures: MemoryAssistantPictureStore(), useSecureEnclave: false,
            beforeRemoving: { scope in await keeper.release(scope) })
        try await service.remove(scope: "a")
        let calls = log.calls
        let stop = try #require(calls.lastIndex(of: "stop a"))
        let files = try #require(calls.lastIndex(of: "files a"))
        #expect(stop < files)
        let keyDeletes = calls.indices.filter { calls[$0].hasPrefix("delete scope.a.") }
        #expect(!keyDeletes.isEmpty)
        #expect(keyDeletes.allSatisfy { $0 > files })
    }

    @Test func releaseDuringAMakeWaitsForItThenStopsAndDeletes() async {
        paired.list = [scope("a")]
        let gate = MakeGate(holding: ["a"])
        let keeper = keeper(gate: gate)
        let pass = Task { await keeper.reconcile() }
        while !gate.isWaiting("a") { await Task.yield() }
        let release = Task { await keeper.release("a") }
        await Task.yield()
        gate.open("a")
        await pass.value
        await release.value
        #expect(Array(log.calls.suffix(2)) == ["stop a", "files a"])
        #expect(model.hosts.isEmpty)
        // The list still holds the scope until its keys are gone; it is not connected again meanwhile.
        await keeper.reconcile()
        #expect(model.hosts.isEmpty)
        #expect(log.calls.filter { $0 == "make a" }.count == 1)
    }

    @Test func aScopeReleasedMidPassIsStoppedAfterThatPass() async {
        paired.list = [scope("x"), scope("y")]
        let gate = MakeGate(holding: ["x"])
        let keeper = keeper(gate: gate)
        let pass = Task { await keeper.reconcile() }
        while !gate.isWaiting("x") { await Task.yield() }
        let release = Task { await keeper.release("y") }
        await Task.yield()
        gate.open("x")
        await pass.value
        await release.value
        #expect(model.hosts.keys.map(\.rawValue) == ["x"])
        #expect(Array(log.calls.suffix(2)) == ["stop y", "files y"])
    }

    @Test func aScopeCanBePairedAgainAfterItsRemoval() async {
        paired.list = [scope("a")]
        let keeper = keeper()
        await keeper.reconcile()
        await keeper.release("a")
        paired.list = []
        await keeper.reconcile()
        paired.list = [scope("a")]
        await keeper.reconcile()
        #expect(model.hosts.keys.map(\.rawValue) == ["a"])
        #expect(log.calls.filter { $0 == "start a" }.count == 2)
    }

    @Test func aScopeWhoseRemovalFailedIsConnectedAgain() async {
        paired.list = [scope("a")]
        let keeper = keeper()
        await keeper.reconcile()
        await keeper.release("a")
        await keeper.reconcile()
        #expect(model.hosts.isEmpty, "still paired, but released")
        await keeper.keep("a")
        #expect(model.hosts.keys.map(\.rawValue) == ["a"])
        #expect(log.calls.filter { $0 == "start a" }.count == 2)
    }

    @Test func everyPassSweepsFoldersOfScopesThatAreNotPaired() async {
        paired.list = [scope("a"), scope("b")]
        await keeper().reconcile()
        #expect(log.calls.last == "sweep a,b")
    }

    @Test func aQuickSuspendThenResumeLeavesEveryRuntimeResumed() async {
        paired.list = [scope("a"), scope("b")]
        let keeper = keeper(slowSuspend: true)
        await keeper.reconcile()
        let suspend = Task { await keeper.suspend() }
        let resume = Task { await keeper.resume() }
        await suspend.value
        await resume.value
        for id in ["a", "b"] {
            let mine = log.calls.filter { $0.hasSuffix(" \(id)") && ($0.hasPrefix("suspend") || $0.hasPrefix("resume")) }
            #expect(mine == ["suspend \(id)", "resume \(id)"])
        }
    }

    @Test func unreadablePairedListChangesNothing() async {
        paired.list = [scope("a")]
        let keeper = MeshLinks(
            model: model, maker: FakeMeshMaker(log: log), scopes: { throw MeshRuntimeError.noHub })
        await keeper.reconcile()
        #expect(log.calls.isEmpty)
        #expect(model.hosts.isEmpty)
    }

    @Test func suspendAndResumeReachEveryMeshOnce() async {
        paired.list = [scope("a"), scope("b")]
        let keeper = keeper()
        await keeper.reconcile()
        await keeper.suspend()
        await keeper.suspend()
        #expect(log.calls.filter { $0.hasPrefix("suspend") }.sorted() == ["suspend a", "suspend b"])
        await keeper.resume()
        await keeper.resume()
        #expect(log.calls.filter { $0.hasPrefix("resume") }.sorted() == ["resume a", "resume b"])
    }

    @Test func aScopeAddedWhileSuspendedIsSuspended() async {
        let keeper = keeper()
        await keeper.suspend()
        paired.list = [scope("a")]
        await keeper.reconcile()
        #expect(log.calls.filter { !$0.hasPrefix("sweep") } == ["make a", "start a", "suspend a"])
    }

    @Test func aScopeThatCannotBeSetUpIsUnavailableAndTheOthersConnect() async {
        paired.list = [scope("bad"), scope("a")]
        await keeper(failing: ["bad"]).reconcile()
        #expect(model.hosts.keys.map(\.rawValue) == ["a"])
        #expect(model.hostNotices[HostID("bad")]?.contains("pair again") == true)
        #expect(model.hostNotices[HostID("a")] == nil)
        #expect(!log.calls.contains("start bad"))
    }

    @Test func anUnavailableScopeThatIsRemovedLosesItsNoticeAndFiles() async {
        paired.list = [scope("bad")]
        let keeper = keeper(failing: ["bad"])
        await keeper.reconcile()
        paired.list = []
        await keeper.reconcile()
        #expect(model.hostNotices.isEmpty)
        #expect(log.calls.contains("files bad"))
    }

    @Test func aMeshThatRecoveredStateGetsANotice() async {
        paired.list = [scope("a")]
        await keeper(recovered: ["a"]).reconcile()
        #expect(model.hosts[HostID("a")] != nil)
        #expect(model.hostNotices[HostID("a")]?.contains("set aside") == true)
    }

    private func scope(_ id: String) -> PairedScope {
        PairedScope(
            scope: id, rootPublicKey: Data([4]), nodeID: "app-1", mailbox: "mb", natsUser: "U",
            hubs: [PairedHub(nodeID: "hub", appWebSocketURLs: ["wss://hub.example.net:443/app"])])
    }
}

/// The paired scopes the keeper reads, changed by the test.
final class PairedScopes: @unchecked Sendable {
    private let lock = NSLock()
    private var scopes: [PairedScope] = []

    var list: [PairedScope] {
        get { lock.withLock { scopes } }
        set { lock.withLock { scopes = newValue } }
    }
}

/// A secret store in memory that writes its changes into the log.
final class LoggingSecretStore: SecretStore, @unchecked Sendable {
    let log: CallLog
    private let inner = InMemorySecretStore()

    init(log: CallLog) {
        self.log = log
    }

    func keys() throws -> [String] { inner.keys() }
    func data(for key: String) throws -> Data? { try inner.data(for: key) }

    func set(_ data: Data, for key: String) throws {
        log.add("set \(key)")
        try inner.set(data, for: key)
    }

    func delete(_ key: String) throws {
        log.add("delete \(key)")
        try inner.delete(key)
    }
}
