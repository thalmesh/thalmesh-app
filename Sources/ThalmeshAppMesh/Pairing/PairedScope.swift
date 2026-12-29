import Foundation

/// A scope this device is enrolled in, as the checked pairing bundle described it. Everything here comes from
/// signed records except `caPathHint`.
public struct PairedScope: Codable, Equatable, Sendable {
    /// The scope id.
    public var scope: String
    /// The scope root's public key (SEC1 uncompressed), the trust anchor.
    public var rootPublicKey: Data
    /// This device's node id.
    public var nodeID: String
    /// This device's mailbox id.
    public var mailbox: String
    /// This device's NATS user public key ("U...").
    public var natsUser: String
    /// The scope's hubs in preference order.
    public var hubs: [PairedHub]
    /// Where the approver said the scope's CA certificate is; informational, never trusted. Nil when not given.
    public var caPathHint: String?

    public init(
        scope: String,
        rootPublicKey: Data,
        nodeID: String,
        mailbox: String,
        natsUser: String,
        hubs: [PairedHub],
        caPathHint: String?
    ) {
        self.scope = scope
        self.rootPublicKey = rootPublicKey
        self.nodeID = nodeID
        self.mailbox = mailbox
        self.natsUser = natsUser
        self.hubs = hubs
        self.caPathHint = caPathHint
    }
}
