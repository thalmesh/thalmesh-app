import Foundation
import ThalmeshIdentity

/// How often a scope's runtime does its upkeep, and its clock and timer; tests pass their own.
struct MeshRuntimeTiming: Sendable {
    /// Between roster pulls once one hub answered.
    var rosterInterval: Duration = .seconds(10 * 60)
    /// Between roster pulls while no hub answered yet.
    var retryDelay: Duration = .seconds(30)
    /// The age at which this device's epoch key is replaced: the app's 6 hours.
    var rotationIntervalMs: Int64 = EpochRotation.appIntervalMs
    /// How long the link may fail before the session says offline.
    var offlineGrace: TimeInterval = 20
    /// The longest one hub's roster pull may take, in seconds.
    var rosterPullLimit: TimeInterval = 60
    /// Now, in unix ms.
    var now: @Sendable () -> Int64 = { Int64(Date().timeIntervalSince1970 * 1000) }
    /// Waits; throws when the task is cancelled.
    var sleep: @Sendable (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
}
