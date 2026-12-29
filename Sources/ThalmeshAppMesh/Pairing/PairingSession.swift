import Foundation
import ThalmeshIdentity
import ThalmeshMessaging

/// The device side of pairing with one scope (contracts 1.7), with the messages pasted as base64url text:
/// `start` shows the commitment, `reveal` takes the approver's challenge and shows R and the code, `complete`
/// takes the signed bundle and saves the paired scope.
///
/// The store is the only state: every step reloads the pending pairing and refuses with `noPending` when it is
/// gone or belongs to a newer start. So a finished, cancelled or replaced session can do nothing, and after a
/// restart `init(resuming:store:)` carries on where it was. A pairing answers exactly one challenge, also across
/// restarts and session values, and expires 15 minutes after it began. Cleaning up never touches the keys of a
/// scope that is paired.
public struct PairingSession: Sendable {
    /// The scope being paired.
    public let scope: String
    /// The commitment C as base64url text, to show to the approver first.
    public let commitmentText: String
    private let store: any SecretStore
    /// R of this session; a stored pending pairing with another R is not this session's.
    private let request: Data

    private init(scope: String, store: any SecretStore, join: Join) {
        self.scope = scope
        self.store = store
        self.request = join.raw
        self.commitmentText = Base64URL.encode(join.commitment)
    }

    /// Begins a pairing: deletes what an earlier unfinished pairing of the scope left, then makes the identity
    /// key, the NATS user nkey and the mailbox and the request R that commits to them. On failure nothing of the
    /// scope is left behind.
    public static func start(
        scope: String,
        nodeID: String,
        store: any SecretStore,
        identity: DeviceIdentity,
        now: Date = .now
    ) throws -> PairingSession {
        guard RosterFields.isScope(scope), RosterFields.isNodeID(nodeID) else {
            throw PairingError.badName
        }
        guard try PairedScopeStore(store: store).scope(scope) == nil else {
            throw PairingError.alreadyPaired(scope)
        }
        try deleteAll(scope: scope, store: store)
        do {
            let join = try Join.new(request: try makeRequest(scope: scope, nodeID: nodeID, store: store, identity: identity))
            try PendingPairing(request: join.raw, challenge: nil, createdAt: now).save(scope: scope, to: store)
            return PairingSession(scope: scope, store: store, join: join)
        } catch {
            try? deleteAll(scope: scope, store: store)
            throw error
        }
    }

    /// Resumes the stored pairing of a scope; nil when none is in progress.
    public init?(resuming scope: String, store: any SecretStore) throws {
        guard let pending = try PendingPairing.load(scope: scope, from: store) else {
            return nil
        }
        self.init(scope: scope, store: store, join: try Self.join(pending))
    }

    /// Takes the approver's challenge and returns R and the code to show. The stored challenge again is accepted
    /// (a resumed pairing); a different one is refused.
    public func reveal(challengeText: String, now: Date = .now) throws -> PairingReveal {
        var pending = try current(now)
        guard let data = Base64URL.decode(challengeText),
              let challenge = try? TMJoinChallenge(serializedBytes: data)
        else {
            throw PairingError.badChallenge
        }
        var join = try Self.join(pending)
        let shown: (request: Data, sas: String)
        do {
            shown = try join.reveal(challenge: challenge)
        } catch IdentityError.secondChallenge {
            throw PairingError.secondChallenge
        } catch {
            throw PairingError.badChallenge
        }
        pending.challenge = try challenge.serializedData()
        try pending.save(scope: scope, to: store)
        return PairingReveal(request: Base64URL.encode(shown.request), sas: shown.sas)
    }

    /// Takes the approver's signed bundle, checks it against the challenge and this device's keys, saves the
    /// paired scope and ends the pairing.
    public func complete(bundleText: String, now: Date = .now) throws -> PairedScope {
        let pending = try current(now)
        guard pending.challenge != nil else {
            throw PairingError.notRevealed
        }
        guard let data = Base64URL.decode(bundleText),
              let signed = try? TMSignedJoinBundle(serializedBytes: data)
        else {
            throw PairingError.badBundle
        }
        let joined: Joined
        do {
            joined = try Self.join(pending).complete(signed, now: Int64(now.timeIntervalSince1970 * 1000))
        } catch {
            throw PairingError.bundleRefused
        }
        let paired = try pairedScope(joined)
        try PairedScopeStore(store: store).save(paired)
        try store.delete(SecretKeys.pending(scope))
        return paired
    }

    /// Abandons the pairing and deletes what it made. Does nothing once it finished or a newer start replaced it.
    public func cancel() throws {
        guard let pending = try PendingPairing.load(scope: scope, from: store), pending.request == request else {
            return
        }
        try Self.discard(scope: scope, store: store)
    }

    /// The stored pending pairing when it is still this session's and not expired; an expired one is discarded.
    private func current(_ now: Date) throws -> PendingPairing {
        guard let pending = try PendingPairing.load(scope: scope, from: store), pending.request == request else {
            throw PairingError.noPending
        }
        guard !pending.isExpired(at: now) else {
            try Self.discard(scope: scope, store: store)
            throw PairingError.expired
        }
        return pending
    }

    private func pairedScope(_ joined: Joined) throws -> PairedScope {
        let node = joined.node.record
        let hubs = PairedHub.reachable(joined.hubs.map {
            PairedHub(nodeID: $0.record.nodeID, appWebSocketURLs: $0.record.appWebsocketUrls)
        })
        guard !hubs.isEmpty else {
            throw PairingError.noReachableHub
        }
        return PairedScope(
            scope: scope,
            rootPublicKey: joined.root.publicKey.sec1,
            nodeID: node.nodeID,
            mailbox: node.mailbox,
            natsUser: node.natsUser,
            hubs: hubs,
            hubCAPem: joined.hubCAPem)
    }
}
