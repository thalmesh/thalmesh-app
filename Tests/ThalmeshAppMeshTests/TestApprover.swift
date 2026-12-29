import Foundation
import Testing
import ThalmeshIdentity
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// Plays the approver of a test scope "scope-a" with the identity library: a root, one admin and one hub.
struct TestApprover {
    static let hubURL = "wss://hub-a.invalid:443"

    let root = SoftwareSigner()
    let admin = SoftwareSigner()
    let records: [TMSignedRecord]
    /// The hub CA the bundles carry, nil for none.
    let hubCAPem: Data?

    init(appURLs: [String] = [Self.hubURL], hubCAPem: Data? = nil) throws {
        self.hubCAPem = hubCAPem
        let root = self.root
        let admin = self.admin
        let hub = SoftwareSigner()
        records = [
            try RosterRecord.sign(signer: root, type: .scope, message: TMScopeRecord.with {
                $0.scope = "scope-a"
                $0.rootPublicKey = root.publicKey.sec1
                $0.hubs = ["hub-a"]
                $0.version = 1
            }),
            try RosterRecord.sign(signer: root, type: .admin, message: TMAdminRecord.with {
                $0.scope = "scope-a"
                $0.adminPublicKey = admin.publicKey.sec1
                $0.keyID = admin.publicKey.keyID.bytes
            }),
            try RosterRecord.sign(signer: admin, type: .node, message: TMNodeRecord.with {
                $0.scope = "scope-a"
                $0.nodeID = "hub-a"
                $0.kind = .node
                $0.identityPublicKey = hub.publicKey.sec1
                $0.keyID = hub.publicKey.keyID.bytes
                $0.mailbox = "hubmailboxaaaaaaaaaa"
                $0.natsUser = "U" + String(repeating: "H", count: 55)
                $0.rolesAllowed = ["hub"]
                $0.hubLeafUrls = ["tls://hub-a.invalid:7422"]
                $0.appWebsocketUrls = appURLs
            }),
        ]
    }

    /// Step 2: the challenge for a commitment, as text.
    func begin(commitmentText: String) throws -> Approval {
        let c = try #require(Base64URL.decode(commitmentText))
        return try Approval.begin(commitment: c, root: root.publicKey.keyID, admin: admin.publicKey.keyID)
    }

    /// Steps 4 to 6: checks R and returns the approver's code and the signed bundle as text.
    func finish(_ approval: Approval, requestText: String) throws -> (sas: String, bundle: String) {
        let r = try #require(Base64URL.decode(requestText))
        let (q, sas) = try approval.finish(reveal: r)
        let node = try ApproverRecords.nodeRecord(admin: admin, request: q, grant: Grant(enrolledAtUnixMs: 1))
        let sb = try ApproverRecords.bundle(
            admin: admin, root: root.publicKey, node: node, records: records, caHint: "", hubCAPem: hubCAPem)
        return (sas, Base64URL.encode(try sb.serializedData()))
    }
}

extension TestApprover {
    /// Runs a session through reveal and complete at `now` and returns the paired scope.
    func pair(_ session: PairingSession, now: Date) throws -> PairedScope {
        let approval = try begin(commitmentText: session.commitmentText)
        let shown = try session.reveal(challengeText: try approval.challengeText, now: now)
        return try session.complete(bundleText: try finish(approval, requestText: shown.request).bundle, now: now)
    }
}

extension Approval {
    /// The challenge as the text the device pastes.
    var challengeText: String {
        get throws { Base64URL.encode(try challenge.serializedData()) }
    }
}
