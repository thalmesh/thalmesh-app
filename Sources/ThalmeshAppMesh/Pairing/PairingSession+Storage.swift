import Foundation
import ThalmeshIdentity
import ThalmeshMessaging

extension PairingSession {
    /// Removes every expired pending pairing, with the keys it made when its scope is not paired. Call it at app
    /// start: a pairing the app was killed in the middle of would otherwise keep its keys for good.
    public static func sweepExpired(store: any SecretStore, now: Date = .now) throws {
        for scope in try store.keys().compactMap(SecretKeys.pendingScope) {
            let pending: PendingPairing?
            do {
                pending = try PendingPairing.load(scope: scope, from: store)
            } catch is DecodingError {
                // Stored but unreadable: it cannot be resumed either. A store error is thrown instead, so a
                // pairing in progress is never thrown away because one read failed.
                try discard(scope: scope, store: store)
                continue
            }
            if let pending, pending.isExpired(at: now) {
                try discard(scope: scope, store: store)
            }
        }
    }

    /// Deletes the pending pairing of a scope, and its identity key and NATS seed unless the scope is paired.
    static func discard(scope: String, store: any SecretStore) throws {
        try store.delete(SecretKeys.pending(scope))
        guard try PairedScopeStore(store: store).scope(scope) == nil else {
            return
        }
        try deleteAll(scope: scope, store: store)
    }

    /// Deletes every per-scope secret. Only for a scope that is not paired.
    static func deleteAll(scope: String, store: any SecretStore) throws {
        for key in SecretKeys.all(scope) {
            try store.delete(key)
        }
    }

    /// Makes the identity key, NATS user and mailbox of a new pairing and the request naming them.
    static func makeRequest(
        scope: String,
        nodeID: String,
        store: any SecretStore,
        identity: DeviceIdentity
    ) throws -> TMJoinRequest {
        let signer = try identity.makeSigner(scope: scope)
        let natsUser = try NatsUserKey.make(scope: scope, store: store)
        let mailbox = try Mailbox.generate()
        return TMJoinRequest.with {
            $0.scope = scope
            $0.nodeID = nodeID
            $0.kind = .app
            $0.identityPublicKey = signer.publicKey.sec1
            $0.natsUser = natsUser
            $0.mailbox = mailbox
        }
    }

    /// The library's join for a stored pending pairing, with its challenge if it answered one.
    static func join(_ pending: PendingPairing) throws -> Join {
        let request = try TMJoinRequest(serializedBytes: pending.request)
        let challenge = try pending.challenge.map { try TMJoinChallenge(serializedBytes: $0) }
        return try Join(request: request, challenge: challenge)
    }
}
