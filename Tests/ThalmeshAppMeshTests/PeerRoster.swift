import Foundation
import ThalmeshIdentity
import ThalmeshMessaging

/// The signed records of "scope-a" with one node a device can send to: `node-b`, with an epoch key made at `now`.
struct PeerRoster {
    let root = SoftwareSigner()
    let records: [TMSignedRecord]

    init(now: Int64) throws {
        let root = self.root
        let admin = SoftwareSigner()
        let node = SoftwareSigner()
        records = [
            try RosterRecord.sign(signer: root, type: .scope, message: TMScopeRecord.with {
                $0.scope = "scope-a"
                $0.rootPublicKey = root.publicKey.sec1
                $0.version = 1
            }),
            try RosterRecord.sign(signer: root, type: .admin, message: TMAdminRecord.with {
                $0.scope = "scope-a"
                $0.adminPublicKey = admin.publicKey.sec1
                $0.keyID = admin.publicKey.keyID.bytes
            }),
            try RosterRecord.sign(signer: admin, type: .node, message: TMNodeRecord.with {
                $0.scope = "scope-a"
                $0.nodeID = "node-b"
                $0.kind = .node
                $0.identityPublicKey = node.publicKey.sec1
                $0.keyID = node.publicKey.keyID.bytes
                $0.mailbox = "mbxdeviceb001"
                $0.natsUser = "U" + String(repeating: "B", count: 55)
                $0.enrolledAtUnixMs = now - 1000
            }),
            try EpochRotation.record(
                signer: node, scope: "scope-a", nodeID: "node-b", key: EpochKey.generate(nowUnixMs: now)),
        ]
    }
}
