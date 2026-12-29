/// How long an allowed permission lasts.
public enum PermissionLength: Hashable, Sendable, Codable {
    case once
    case minutes(Int)

    /// The button title, e.g. "Allow once", "Allow 1 hour".
    public var allowTitle: String {
        switch self {
        case .once:
            return "Allow once"
        case .minutes(let minutes) where minutes % 60 == 0:
            let hours = minutes / 60
            return hours == 1 ? "Allow 1 hour" : "Allow \(hours) hours"
        case .minutes(let minutes):
            return "Allow \(minutes) min"
        }
    }
}
