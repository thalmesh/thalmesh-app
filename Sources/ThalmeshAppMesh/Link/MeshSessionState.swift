import Foundation

/// Whether a mesh session has a link to one of the scope's hubs.
public enum MeshSessionState: Hashable, Sendable {
    /// Dialling a hub, at the start or after the link dropped.
    case connecting
    /// A hub answers.
    case connected
    /// No hub answered since this time.
    case offline(since: Date)
}
