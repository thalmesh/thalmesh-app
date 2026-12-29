import Foundation
import ThalmeshAppCore

/// Keeps one mesh link per paired scope connected to the app model: a scope that appears is connected and
/// started, one that goes away is stopped, disconnected and loses its files, and the app going to the
/// background or coming back suspends and resumes every runtime. One per app.
///
/// A scope that cannot be set up (no hub CA, a missing key) is not connected: its host gets a sentence in
/// `AppModel.hostNotices` instead, and the others carry on. It is tried again at the next `reconcile()`.
@MainActor
public final class MeshLinks {
    private let model: AppModel
    private let maker: any ScopeMeshMaker
    private let scopes: @Sendable () throws -> [PairedScope]
    private var running: [String: any ScopeMesh] = [:]
    private var unavailable: Set<String> = []
    private var suspended = false
    private var reconciling = false
    private var reconcileAgain = false

    /// `scopes` reads the paired scopes, for example from `PairedScopeStore.list`.
    public init(
        model: AppModel,
        maker: any ScopeMeshMaker,
        scopes: @escaping @Sendable () throws -> [PairedScope]
    ) {
        self.model = model
        self.maker = maker
        self.scopes = scopes
    }

    /// Makes the connected hosts match the paired scopes. A call that comes while another runs makes it go round
    /// once more, so the last state read wins.
    public func reconcile() async {
        guard !reconciling else {
            reconcileAgain = true
            return
        }
        reconciling = true
        repeat {
            reconcileAgain = false
            await syncOnce()
        } while reconcileAgain
        reconciling = false
    }

    /// Stops the mesh of `scope` and deletes its files. The pairing service calls it before it deletes the
    /// scope's keys, so the order of a removal is: runtime, files, keys.
    public func release(_ scope: String) async {
        await drop(scope)
    }

    /// For the app going to the background: every runtime sends what is waiting and closes.
    public func suspend() async {
        guard !suspended else {
            return
        }
        suspended = true
        await each { await $0.suspend() }
    }

    /// For the app coming back.
    public func resume() async {
        guard suspended else {
            return
        }
        suspended = false
        await each { await $0.resume() }
    }

    private func syncOnce() async {
        guard let wanted = try? scopes() else {
            return
        }
        let ids = Set(wanted.map(\.scope))
        for id in Set(running.keys).union(unavailable) where !ids.contains(id) {
            await drop(id)
        }
        for scope in wanted where running[scope.scope] == nil {
            await add(scope)
        }
    }

    private func add(_ scope: PairedScope) async {
        let id = HostID(scope.scope)
        do {
            let mesh = try await maker.makeMesh(for: scope)
            running[scope.scope] = mesh
            unavailable.remove(scope.scope)
            let item = MeshPairingService.item(scope)
            model.connect(
                mesh.link,
                summary: HostSummary(id: id, name: item.scope, detail: item.address, state: .connecting))
            model.setNotice(mesh.recovered ? MeshLinkProblem.recovered : nil, for: id)
            await mesh.start()
            if suspended {
                await mesh.suspend()
            }
        } catch {
            unavailable.insert(scope.scope)
            model.setNotice(MeshLinkProblem.text(for: error), for: id)
        }
    }

    private func drop(_ scope: String) async {
        let mesh = running.removeValue(forKey: scope)
        unavailable.remove(scope)
        model.disconnect(HostID(scope))
        model.setNotice(nil, for: HostID(scope))
        await mesh?.stop()
        do {
            try maker.deleteFiles(of: scope)
        } catch {
            ScopeRuntime.log.error("scope files not deleted: \(String(describing: error), privacy: .private)")
        }
    }

    private func each(_ work: @escaping @Sendable (any ScopeMesh) async -> Void) async {
        let meshes = Array(running.values)
        await withTaskGroup(of: Void.self) { group in
            for mesh in meshes {
                group.addTask { await work(mesh) }
            }
        }
    }
}
