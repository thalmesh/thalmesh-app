import Foundation

/// When the app asks to be unlocked: at the first launch, and when it comes back after being away for longer
/// than the limit.
public enum LockPolicy {
    /// How long the app may be away before it locks again, in seconds.
    public static let defaultAwayLimit: TimeInterval = 300

    /// `lastActive` is when the app last left the foreground, nil when it never ran since launch.
    public static func shouldLock(lastActive: Date?, now: Date, awayLimit: TimeInterval) -> Bool {
        guard let lastActive else {
            return true
        }
        return now.timeIntervalSince(lastActive) > awayLimit
    }
}
