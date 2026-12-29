import Foundation

/// One hub of a paired scope, from its signed record.
public struct PairedHub: Codable, Equatable, Sendable {
    /// The hub's node id.
    public var nodeID: String
    /// The WebSocket URLs the app dials, in order.
    public var appWebSocketURLs: [String]

    public init(nodeID: String, appWebSocketURLs: [String]) {
        self.nodeID = nodeID
        self.appWebSocketURLs = appWebSocketURLs
    }
}
