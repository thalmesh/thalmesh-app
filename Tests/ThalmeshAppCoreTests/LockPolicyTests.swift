import Foundation
import Testing
@testable import ThalmeshAppCore

@Suite struct LockPolicyTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)

    @Test func firstLaunchLocks() {
        #expect(LockPolicy.shouldLock(lastActive: nil, now: now, awayLimit: 300))
    }

    @Test func shortAbsenceStaysUnlocked() {
        #expect(!LockPolicy.shouldLock(lastActive: now.addingTimeInterval(-60), now: now, awayLimit: 300))
    }

    @Test func exactlyTheLimitStaysUnlocked() {
        #expect(!LockPolicy.shouldLock(lastActive: now.addingTimeInterval(-300), now: now, awayLimit: 300))
    }

    @Test func longerThanTheLimitLocks() {
        #expect(LockPolicy.shouldLock(lastActive: now.addingTimeInterval(-301), now: now, awayLimit: 300))
    }

    @Test func aClockSetBackLocks() {
        #expect(LockPolicy.shouldLock(lastActive: now.addingTimeInterval(60), now: now, awayLimit: 300))
    }

    @Test func aNegativeAwayTimeLocks() {
        #expect(LockPolicy.shouldLock(awayFor: -1, awayLimit: 300))
        #expect(!LockPolicy.shouldLock(awayFor: 0, awayLimit: 300))
    }
}
