import Foundation
import Observation
import SwiftUI
import ThalmeshAppCore

/// Whether the app is locked. It starts locked, and locks again when the app comes back after being away for
/// longer than `LockPolicy.defaultAwayLimit`. Opening a chat never asks for anything.
@MainActor
@Observable
final class AppLock {
    private(set) var isLocked: Bool
    private var lastActive: Date?

    init(enabled: Bool) {
        isLocked = enabled
    }

    func scenePhaseChanged(to phase: ScenePhase) {
        switch phase {
        case .background:
            lastActive = Date()
        case .active:
            if lastActive != nil, LockPolicy.shouldLock(
                lastActive: lastActive,
                now: Date(),
                awayLimit: LockPolicy.defaultAwayLimit) {
                isLocked = true
            }
            lastActive = nil
        case .inactive:
            break
        @unknown default:
            break
        }
    }

    func unlock() async -> Bool {
        guard isLocked else {
            return true
        }
        let confirmed = await DeviceAuth.confirm(reason: "Unlock to see your chats.")
        if confirmed {
            isLocked = false
        }
        return confirmed
    }
}
