import CryptoKit
import Foundation
import ThalmeshAppCore

/// Core's `PairingService` over `PairingSession` and `PairedScopeStore`. It keeps the session of the pairing in
/// progress between the steps; after a restart `pending()` finds the stored one again. Expired pairings are
/// swept on the first call, off the main thread. Removing a host also forgets the picture of the assistant it
/// offered.
public actor MeshPairingService: PairingService {
    public nonisolated let isHardwareBacked: Bool
    private let store: any SecretStore
    private let pictures: any AssistantPictureStore
    private let identity: DeviceIdentity
    private let beforeRemoving: (@Sendable (String) async -> Void)?
    private let removalFailed: (@Sendable (String) async -> Void)?
    private var session: PairingSession?
    private var swept = false

    /// `store` is the Keychain in the app; `pictures` keeps the assistant pictures the hosts offered, and loses a
    /// host's when it is removed; `useSecureEnclave` defaults to whether this device has one. `beforeRemoving` is
    /// awaited with the scope id when a host is removed, before its keys go: the app stops the host's mesh and
    /// deletes its files there. `removalFailed` hears the scope id when its keys could not be deleted after
    /// that: the host stays paired, and the app may connect it again.
    public init(
        store: any SecretStore,
        pictures: any AssistantPictureStore,
        useSecureEnclave: Bool = SecureEnclave.isAvailable,
        beforeRemoving: (@Sendable (String) async -> Void)? = nil,
        removalFailed: (@Sendable (String) async -> Void)? = nil
    ) {
        self.store = store
        self.pictures = pictures
        self.beforeRemoving = beforeRemoving
        self.removalFailed = removalFailed
        identity = DeviceIdentity(store: store, useSecureEnclave: useSecureEnclave)
        isHardwareBacked = identity.isHardwareBacked
    }

    /// Starts a new pairing; one in progress for another scope is cancelled first.
    public func start(scope: String, node: String) throws -> String {
        sweepOnce()
        try session?.cancel()
        session = nil
        let started = try PairingSession.start(scope: scope, nodeID: node, store: store, identity: identity)
        session = started
        return started.commitmentText
    }

    public func reveal(challenge: String) throws -> (request: String, code: String) {
        let shown = try current().reveal(challengeText: challenge)
        return (shown.request, shown.sas)
    }

    public func complete(bundle: String) throws -> PairedHostItem {
        let paired = try current().complete(bundleText: bundle)
        session = nil
        return Self.item(paired)
    }

    public func cancel() throws {
        try session?.cancel()
        session = nil
    }

    /// The newest stored pairing in progress, at the step it reached; a stored pairing that cannot be read is
    /// skipped. A pairing that answered its challenge shows its request and code again: the session accepts the
    /// same challenge twice.
    public func pending() throws -> PairingStep? {
        try PairingSession.sweepExpired(store: store)
        let stored = try store.keys().compactMap(SecretKeys.pendingScope).compactMap { scope in
            (try? PendingPairing.load(scope: scope, from: store)).flatMap { $0 }.map { (scope, $0) }
        }
        guard let (scope, pending) = stored.max(by: { $0.1.createdAt < $1.1.createdAt }),
              let resumed = try PairingSession(resuming: scope, store: store)
        else {
            return nil
        }
        session = resumed
        guard let challenge = pending.challenge else {
            return .commitment(scope: scope, text: resumed.commitmentText)
        }
        let shown = try resumed.reveal(challengeText: Base64URL.encode(challenge))
        return .code(scope: scope, request: shown.request, code: shown.sas)
    }

    public func pairedHosts() throws -> [PairedHostItem] {
        sweepOnce()
        return try PairedScopeStore(store: store).list().map(Self.item)
    }

    public func remove(scope: String) async throws {
        await beforeRemoving?(scope)
        do {
            try PairedScopeStore(store: store).remove(scope)
        } catch {
            await removalFailed?(scope)
            throw error
        }
        // The host is gone either way; a picture left behind is shown by no one.
        try? pictures.remove(scope: scope)
    }

    /// Removes expired pairings once per launch. A failed sweep is not fatal: starting a pairing replaces what an
    /// old one of the same scope left, and `pending()` sweeps again.
    private func sweepOnce() {
        guard !swept else {
            return
        }
        swept = true
        try? PairingSession.sweepExpired(store: store)
    }

    private func current() throws -> PairingSession {
        guard let session else {
            throw PairingError.noPending
        }
        return session
    }

    /// The list item of a paired scope: its first hub's first address as host and port, and whether a hub CA is
    /// pinned.
    static func item(_ paired: PairedScope) -> PairedHostItem {
        let url = paired.hubs.first?.appWebSocketURLs.first ?? ""
        var address = url
        if let parts = URLComponents(string: url), let host = parts.host {
            address = parts.port.map { "\(host):\($0)" } ?? host
        }
        return PairedHostItem(scope: paired.scope, address: address, hasHubCA: paired.hubCAPem != nil)
    }
}
