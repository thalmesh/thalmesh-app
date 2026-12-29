import Foundation
import ThalmeshIdentity

/// One epoch key as the vault keeps it: the private scalar and its two times.
struct StoredEpochKey: Codable, Equatable {
    var scalar: Data
    var createdAtUnixMs: Int64
    var supersededAtUnixMs: Int64

    init(_ key: EpochKey) {
        scalar = key.rawRepresentation
        createdAtUnixMs = key.createdAtUnixMs
        supersededAtUnixMs = key.supersededAtUnixMs
    }

    /// The key, nil when the scalar does not parse.
    var key: EpochKey? {
        try? EpochKey(scalar: scalar, createdAtUnixMs: createdAtUnixMs, supersededAtUnixMs: supersededAtUnixMs)
    }
}
