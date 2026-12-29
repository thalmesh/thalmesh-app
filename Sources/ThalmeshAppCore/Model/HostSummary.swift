/// A host in the hosts list.
public struct HostSummary: Hashable, Sendable, Identifiable {
    public let id: HostID
    /// The name the owner gave it.
    public var name: String
    /// What to show under the name: an address, or "3 hosts" for a cluster.
    public var detail: String
    public var state: HostState

    public init(id: HostID, name: String, detail: String, state: HostState) {
        self.id = id
        self.name = name
        self.detail = detail
        self.state = state
    }
}
