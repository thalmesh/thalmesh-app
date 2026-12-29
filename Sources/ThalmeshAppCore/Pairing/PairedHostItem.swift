/// A host this device is paired with, as the hosts list shows it.
public struct PairedHostItem: Hashable, Sendable, Identifiable {
    /// The scope id, also the name shown until hosts have names of their own.
    public let scope: String
    /// The address of the hub the app dials first, e.g. "hub.example.net:443".
    public let address: String
    /// Whether the pairing bundle carried a hub CA, which the app then pins for the hubs.
    public let hasHubCA: Bool

    public var id: String { scope }

    public init(scope: String, address: String, hasHubCA: Bool = false) {
        self.scope = scope
        self.address = address
        self.hasHubCA = hasHubCA
    }

    /// The state in words. There is no live connection yet, so it is always the same.
    public var stateText: String {
        "Paired · not connected yet"
    }

    /// Whether the hub CA is pinned, in words.
    public var hubCAText: String {
        hasHubCA ? "Hub CA pinned" : "No hub CA in the bundle"
    }
}
