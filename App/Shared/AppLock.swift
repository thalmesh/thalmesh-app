import Observation
import SwiftUI
import ThalmeshAppCore

/// Whether the app is locked. It starts locked, and locks again when the app comes back after being away for
/// longer than `LockPolicy.defaultAwayLimit`, measured with a clock that cannot be set back. One per app, fed
/// by the app-level scene phase, so several windows never ask twice. Opening a chat never asks for anything.
@MainActor
@Observable
final class AppLock {
    private(set) var isLocked: Bool
    /// Why the last unlock did not work, for the lock cover. Nil after a cancel: the user knows.
    private(set) var failure: String?
    /// Shown instead of a lock when the device has no passcode to unlock with.
    private(set) var passcodeNotice: String?

    private let awayStartsWhenInactive: Bool
    private var awayStart: ContinuousClock.Instant?
    private var promptPending: Bool
    private var prompting = false

    /// `awayStartsWhenInactive`: a Mac app is away when it is not the active app; an iPhone app when it is in
    /// the background (the system's own prompt makes it inactive for a moment).
    init(enabled: Bool, awayStartsWhenInactive: Bool = false) {
        isLocked = enabled
        promptPending = enabled
        self.awayStartsWhenInactive = awayStartsWhenInactive
    }

    func scenePhaseChanged(to phase: ScenePhase) {
        switch phase {
        case .background:
            awayStart = awayStart ?? .now
            lockIfAwayTooLong()
        case .inactive:
            if awayStartsWhenInactive {
                awayStart = awayStart ?? .now
            }
            lockIfAwayTooLong()
        case .active:
            lockIfAwayTooLong()
            awayStart = nil
            if isLocked, promptPending {
                promptPending = false
                Task { _ = await unlock() }
            }
        @unknown default:
            break
        }
    }

    /// The Mac's own signal: SwiftUI's scene phase stays active while another app is in front, so the app feeds
    /// `NSApplication`'s did-resign and did-become-active here as well.
    func appActiveChanged(_ active: Bool) {
        scenePhaseChanged(to: active ? .active : .inactive)
    }

    func unlock() async -> Bool {
        guard isLocked else {
            return true
        }
        guard !prompting else {
            return false
        }
        prompting = true
        defer { prompting = false }
        switch await DeviceAuth.confirm(reason: "Unlock to see your chats.") {
        case .confirmed:
            failure = nil
            passcodeNotice = nil
            isLocked = false
        case .noPasscode:
            failure = nil
            passcodeNotice = "Set a device passcode to protect this app."
            isLocked = false
        case .cancelled:
            failure = nil
        case .unavailable(let reason):
            failure = reason
        }
        return !isLocked
    }

    private func lockIfAwayTooLong() {
        guard let awayStart, !isLocked else {
            return
        }
        let away = awayStart.duration(to: .now)
        let seconds = Double(away.components.seconds) + Double(away.components.attoseconds) / 1e18
        if LockPolicy.shouldLock(awayFor: seconds, awayLimit: LockPolicy.defaultAwayLimit) {
            isLocked = true
            promptPending = true
            resignFocus()
        }
    }

    /// Drops the keyboard (or the Mac's text focus) so nothing can type into the content under the cover.
    private func resignFocus() {
        #if canImport(UIKit)
        UIApplication.shared.sendAction(#selector(UIResponder.resignFirstResponder), to: nil, from: nil, for: nil)
        #elseif canImport(AppKit)
        NSApp.keyWindow?.makeFirstResponder(nil)
        #endif
    }
}
