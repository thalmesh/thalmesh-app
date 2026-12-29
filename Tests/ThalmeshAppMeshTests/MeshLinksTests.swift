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

    private func keeper(failing: Set<String> = [], recovered: Set<String> = []) -> MeshLinks {
        let maker = FakeMeshMaker(log: log, failing: failing, recovered: recovered)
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
        #expect(log.calls == ["make a", "start a"])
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
        let service = MeshPairingService(
            store: store, pictures: MemoryAssistantPictureStore(), useSecureEnclave: false,
            beforeRemoving: { [log] scope in
                log.add("stop \(scope)")
                log.add("files \(scope)")
            })
        try PairedScopeStore(store: store).save(scope("a"))
        try store.set(Data([1]), for: SecretKeys.natsSeed("a"))
        store.log.add("-")
        try await service.remove(scope: "a")
        let calls = log.calls
        #expect(Array(calls.suffix(from: calls.firstIndex(of: "-")! + 1).prefix(3)) == ["stop a", "files a", "set paired-scopes"])
        #expect(calls.last == "delete scope.a.pending")
        #expect(calls.firstIndex(of: "files a")! < calls.firstIndex(of: "delete scope.a.nats-seed")!)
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
        #expect(log.calls == ["make a", "start a", "suspend a"])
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
