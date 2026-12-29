/// Where a line written on this device is. Lines from the other side are always `.served`.
public enum Delivery: Hashable, Sendable, Codable {
    /// Shown at once, not yet taken by the host.
    case sending
    /// The host took it (its write reply); the served copy has not come back yet.
    case sent
    /// The host's own copy of the line; nothing more to wait for.
    case served
    /// It failed for this reason; Send again retries with the same line id.
    case failed(reason: String)
    /// The try ended without an answer, so the line may have arrived. Sending it again is safe: the host
    /// applies a line id once.
    case unsure

    /// The line still waits for the host.
    public var isPending: Bool {
        switch self {
        case .sending:
            return true
        default:
            return false
        }
    }

    /// The user can send it again.
    public var canRetry: Bool {
        switch self {
        case .failed, .unsure:
            return true
        default:
            return false
        }
    }
}
