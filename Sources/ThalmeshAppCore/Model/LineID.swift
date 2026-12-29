import Foundation

/// A chat line's id. A line written on this device gets a random id when it is drafted and keeps it across
/// every try, so a host that sees the same line twice applies it once.
public struct LineID: Hashable, Sendable, Codable, CustomStringConvertible {
    public let rawValue: String

    public init(_ rawValue: String) {
        self.rawValue = rawValue
    }

    /// A fresh id for a line written on this device.
    public static func fresh() -> LineID {
        LineID(UUID().uuidString.lowercased())
    }

    public var description: String { rawValue }
}
