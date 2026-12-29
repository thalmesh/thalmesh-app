import Foundation
import ThalmeshIdentity
import ThalmeshMessaging

/// The device side of pairing with one scope (contracts 1.7), with the messages pasted as base64url text:
/// `start` shows the commitment, `reveal` takes the approver's challenge and shows R and the code, `complete`
/// takes the signed bundle and saves the paired scope.
///
/// Every step is stored, so after a restart `init(resuming:store:)` carries on where it was. A pairing answers
/// exactly one challenge, also across restarts, and expires 15 minutes after it began.
public struct PairingSession: Sendable {
    /// The scope being paired.
    public let scope: String
    private let store: any SecretStore
    private var pending: PendingPairing
    private var join: Join

    private init(scope: String, store: any SecretStore, pending: PendingPairing, join: Join) {
        self.scope = scope
        self.store = store
        self.pending = pending
        self.join = join
    }

    /// The commitment C as base64url text, to show to the approver first.
    public var commitmentText: String {
        Base64URL.encode(join.commitment)
    }

    /// Begins a pairing: makes the identity key, the NATS user nkey and the mailbox for the scope and the
    /// request R that commits to them. Replaces any pairing in progress for the scope.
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
        let signer = try identity.makeSigner(scope: scope)
        let natsUser = try NatsUserKey.make(scope: scope, store: store)
        let mailbox = try Mailbox.generate()
        let request = TMJoinRequest.with {
            $0.scope = scope
            $0.nodeID = nodeID
            $0.kind = .app
            $0.identityPublicKey = signer.publicKey.sec1
            $0.natsUser = natsUser
            $0.mailbox = mailbox
        }
        let join = try Join.new(request: request)
        let pending = PendingPairing(request: join.raw, challenge: nil, createdAt: now)
        try pending.save(scope: scope, to: store)
        return PairingSession(scope: scope, store: store, pending: pending, join: join)
    }

    /// Resumes the stored pairing of a scope; nil when none is in progress.
    public init?(resuming scope: String, store: any SecretStore) throws {
        guard let pending = try PendingPairing.load(scope: scope, from: store) else {
            return nil
        }
        let request = try TMJoinRequest(serializedBytes: pending.request)
        let challenge = try pending.challenge.map { try TMJoinChallenge(serializedBytes: $0) }
        let join = try Join(request: request, challenge: challenge)
        self.init(scope: scope, store: store, pending: pending, join: join)
    }

    /// Takes the approver's challenge and returns R and the code to show. The same challenge again is accepted
    /// (a resumed pairing); a different one is refused.
    public mutating func reveal(challengeText: String, now: Date = .now) throws -> PairingReveal {
        try checkNotExpired(now)
        guard let data = Base64URL.decode(challengeText),
              let challenge = try? TMJoinChallenge(serializedBytes: data)
        else {
            throw PairingError.badChallenge
        }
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
        try checkNotExpired(now)
        guard pending.challenge != nil else {
            throw PairingError.notRevealed
        }
        guard let data = Base64URL.decode(bundleText),
              let signed = try? TMSignedJoinBundle(serializedBytes: data)
        else {
            throw PairingError.badBundle
        }
        let joined: Joined
        let bundle: TMJoinBundle
        do {
            joined = try join.complete(signed, now: Int64(now.timeIntervalSince1970 * 1000))
            bundle = try TMJoinBundle(serializedBytes: signed.bundle)
        } catch {
            throw PairingError.bundleRefused
        }
        let paired = pairedScope(joined, caPathHint: bundle.caCertPathHint)
        try PairedScopeStore(store: store).save(paired)
        try store.delete(SecretKeys.pending(scope))
        return paired
    }

    /// Abandons the pairing and deletes everything it made.
    public func cancel() throws {
        for key in SecretKeys.all(scope) {
            try store.delete(key)
        }
    }

    private func checkNotExpired(_ now: Date) throws {
        guard !pending.isExpired(at: now) else {
            try cancel()
            throw PairingError.expired
        }
    }

    private func pairedScope(_ joined: Joined, caPathHint: String) -> PairedScope {
        let node = joined.node.record
        return PairedScope(
            scope: scope,
            rootPublicKey: joined.root.publicKey.sec1,
            nodeID: node.nodeID,
            mailbox: node.mailbox,
            natsUser: node.natsUser,
            hubs: joined.hubs.map { PairedHub(nodeID: $0.record.nodeID, appWebSocketURLs: $0.record.appWebsocketUrls) },
            caPathHint: caPathHint.isEmpty ? nil : caPathHint)
    }
}
