/// A paired host or cluster, as this device knows it: a Thalmesh scope it is enrolled in.
public struct HostID: Hashable, Sendable, Codable, CustomStringConvertible {
    public let rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    public var description: String { rawValue }
}
