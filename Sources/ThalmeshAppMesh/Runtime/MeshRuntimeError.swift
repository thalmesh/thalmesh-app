/// Why the mesh of a paired scope cannot be set up.
public enum MeshRuntimeError: Error, Equatable, Sendable {
    /// The pairing carried no hub CA. The app never falls back to the system's trust store for the hubs.
    case noHubCA
    /// No hub of the scope has a `wss://` URL.
    case noHub
    /// The scope has no stored NATS user key.
    case noCredential
    /// The scope has no stored identity key.
    case noIdentityKey
    /// The scope's root public key does not parse.
    case badRootKey
    /// A stored epoch key does not parse; it is left alone.
    case unreadableEpochKey
}
