import Foundation

/// When the app asks to be unlocked: at the first launch, and when it comes back after being away for longer
/// than the limit.
public enum LockPolicy {
    /// How long the app may be away before it locks again, in seconds.
    public static let defaultAwayLimit: TimeInterval = 300

    /// `lastActive` is when the app last left the foreground, nil when it never ran since launch. Wall-clock
    /// dates: prefer `shouldLock(awayFor:awayLimit:)` with a monotonic measure.
    public static func shouldLock(lastActive: Date?, now: Date, awayLimit: TimeInterval) -> Bool {
        shouldLock(awayFor: lastActive.map { now.timeIntervalSince($0) }, awayLimit: awayLimit)
    }

    /// `awayFor` is how long the app was away in seconds, nil when it never ran since launch. A negative time
    /// (a clock set back) locks.
    public static func shouldLock(awayFor: TimeInterval?, awayLimit: TimeInterval) -> Bool {
        guard let awayFor else {
            return true
        }
        return awayFor < 0 || awayFor > awayLimit
    }
}
