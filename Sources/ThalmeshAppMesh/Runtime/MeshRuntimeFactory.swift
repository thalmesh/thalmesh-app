import Foundation
import ThalmeshClient
import ThalmeshIdentity

/// Builds the mesh of a paired scope: the seam the app calls, once per paired scope, to get the scope's host
/// link and the runtime under it.
///
/// The app shows the link, starts the runtime (`start()`), suspends and resumes it with the app, and stops both
/// when the scope goes away or the app no longer needs it. The link saves what it knows into the scope's folder
/// after each message that changed it, and a later `makeLink` starts from that.
public struct MeshRuntimeFactory: Sendable {
    let secrets: any SecretStore
    let identity: DeviceIdentity
    let base: URL
    let timing: MeshRuntimeTiming
    let makeTransport: @Sendable (ScopeConfig) throws -> any MailboxTransport

    /// A factory over the app's secret store that keeps each scope's files in a folder of `base` (by default
    /// `ScopeFolder.defaultBase()`).
    public init(secrets: any SecretStore, base: URL? = nil) throws {
        self.init(
            secrets: secrets,
            identity: DeviceIdentity(store: secrets),
            base: try base ?? ScopeFolder.defaultBase(),
            timing: MeshRuntimeTiming(),
            makeTransport: { try NatsMailboxTransport(config: $0) })
    }

    init(
        secrets: any SecretStore,
        identity: DeviceIdentity,
        base: URL,
        timing: MeshRuntimeTiming,
        makeTransport: @escaping @Sendable (ScopeConfig) throws -> any MailboxTransport
    ) {
        self.secrets = secrets
        self.identity = identity
        self.base = base
        self.timing = timing
        self.makeTransport = makeTransport
    }

    /// The host link of `scope`, restored from its saved state and saving into it, over a new runtime that is
    /// not started yet. Throws `MeshRuntimeError` when the scope lacks its hub CA, a hub or a stored key, and
    /// what opening the stores threw.
    public func makeLink(for scope: PairedScope) async throws -> (MeshHostLink, ScopeRuntime) {
        let runtime = try makeRuntime(for: scope)
        let file = MeshLinkStateFile(folder: runtime.folder)
        let saved: MeshLinkState
        do {
            saved = try file.load()
        } catch {
            await runtime.stop()
            throw error
        }
        let link = MeshHostLink(session: runtime, scope: scope, restoring: saved)
        await link.observeChanges { state in
            do {
                try file.save(state)
            } catch {
                ScopeRuntime.log.error("link state not saved: \(String(describing: error), privacy: .private)")
            }
        }
        return (link, runtime)
    }

    /// The runtime of `scope`, not started.
    func makeRuntime(for scope: PairedScope) throws -> ScopeRuntime {
        let folder = ScopeFolder(base: base, scope: scope.scope)
        guard let credential = try NatsUserKey.credential(scope: scope.scope, store: secrets) else {
            throw MeshRuntimeError.noCredential
        }
        let config = try MeshScopeConfig.make(for: scope, credential: credential, folder: folder)
        guard let signer = try identity.signer(scope: scope.scope) else {
            throw MeshRuntimeError.noIdentityKey
        }
        guard let rootKey = try? IdentityPublicKey(sec1: scope.rootPublicKey) else {
            throw MeshRuntimeError.badRootKey
        }
        let root = RootKey(scope: scope.scope, publicKey: rootKey)
        let parts = try makeParts(scope: scope, config: config, signer: signer, root: root, folder: folder)
        return ScopeRuntime(parts: parts, timing: timing)
    }
}
