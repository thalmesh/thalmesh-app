import Foundation

/// One hub of a paired scope, from its signed record.
public struct PairedHub: Codable, Equatable, Sendable {
    /// The hub's node id.
    public var nodeID: String
    /// The `wss://` URLs the app dials, in order.
    public var appWebSocketURLs: [String]

    public init(nodeID: String, appWebSocketURLs: [String]) {
        self.nodeID = nodeID
        self.appWebSocketURLs = appWebSocketURLs
    }

    /// The hubs the app can reach: each keeps only its `wss://` URLs, and hubs left with none are dropped.
    static func reachable(_ hubs: [PairedHub]) -> [PairedHub] {
        hubs.compactMap { hub in
            let urls = hub.appWebSocketURLs.filter { $0.lowercased().hasPrefix("wss://") }
            return urls.isEmpty ? nil : PairedHub(nodeID: hub.nodeID, appWebSocketURLs: urls)
        }
    }
}
