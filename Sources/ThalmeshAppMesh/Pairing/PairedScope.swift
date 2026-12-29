import Foundation

/// A scope this device is enrolled in, as the checked pairing bundle described it. Everything here comes from
/// the admin-signed bundle.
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
    /// The scope's hubs in preference order, each with at least one `wss://` URL.
    public var hubs: [PairedHub]
    /// The hub CA the bundle carried, as plain PEM checked by the identity library: the only trust anchor for the
    /// hubs. Nil when the bundle had none, and for scopes saved before the app kept it.
    public var hubCAPem: Data?

    public init(
        scope: String,
        rootPublicKey: Data,
        nodeID: String,
        mailbox: String,
        natsUser: String,
        hubs: [PairedHub],
        hubCAPem: Data? = nil
    ) {
        self.scope = scope
        self.rootPublicKey = rootPublicKey
        self.nodeID = nodeID
        self.mailbox = mailbox
        self.natsUser = natsUser
        self.hubs = hubs
        self.hubCAPem = hubCAPem
    }
}
