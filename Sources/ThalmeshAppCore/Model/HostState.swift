import Foundation

/// Whether the app can reach a host right now.
public enum HostState: Hashable, Sendable {
    case connecting
    /// Connected; the last round trip took this long, when known.
    case online(roundTripMs: Int?)
    /// No answer since this time.
    case offline(since: Date)

    public var isOnline: Bool {
        if case .online = self {
            return true
        }
        return false
    }
}
