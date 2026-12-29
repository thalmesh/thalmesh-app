import CryptoKit
import Foundation
import ThalmeshAppUI

/// The screens' `PairingService` over `PairingSession` and `PairedScopeStore`. It keeps the session of the
/// pairing in progress between the steps; after a restart `pending()` finds the stored one again. Expired
/// pairings are swept when the service is made.
public actor MeshPairingService: PairingService {
    public nonisolated let isHardwareBacked: Bool
    private let store: any SecretStore
    private let identity: DeviceIdentity
    private var session: PairingSession?

    /// `store` is the Keychain in the app; `useSecureEnclave` defaults to whether this device has one.
    public init(store: any SecretStore, useSecureEnclave: Bool = SecureEnclave.isAvailable) {
        self.store = store
        identity = DeviceIdentity(store: store, useSecureEnclave: useSecureEnclave)
        isHardwareBacked = identity.isHardwareBacked
        // A failed sweep is not fatal: the next start of a pairing replaces what it left, and the next launch
        // sweeps again.
        try? PairingSession.sweepExpired(store: store)
    }

    public func start(scope: String, node: String) throws -> String {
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
        defer { session = nil }
        try session?.cancel()
    }

    /// The first stored pairing in progress, at the step it reached. A pairing that answered its challenge
    /// shows its request and code again: the session accepts the same challenge twice.
    public func pending() throws -> PairingStep? {
        try PairingSession.sweepExpired(store: store)
        for scope in try store.keys().compactMap(SecretKeys.pendingScope) {
            guard let resumed = try PairingSession(resuming: scope, store: store),
                  let stored = try PendingPairing.load(scope: scope, from: store)
            else {
                continue
            }
            session = resumed
            guard let challenge = stored.challenge else {
                return .commitment(scope: scope, text: resumed.commitmentText)
            }
            let shown = try resumed.reveal(challengeText: Base64URL.encode(challenge))
            return .code(scope: scope, request: shown.request, code: shown.sas)
        }
        return nil
    }

    public func pairedHosts() throws -> [PairedHostItem] {
        try PairedScopeStore(store: store).list().map(Self.item)
    }

    public func remove(scope: String) throws {
        try PairedScopeStore(store: store).remove(scope)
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
