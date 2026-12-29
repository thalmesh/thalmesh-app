import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

/// The app's shell under the lock cover. On the iPhone a privacy cover also hides it in the app switcher.
/// The scene phase that drives the lock is read once, by the app, not here: every window shows the same lock.
struct RootView: View {
    let model: AppModel
    let gate: ApprovalGate
    let lock: AppLock
    let coversWhenInactive: Bool
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            AppShell(model: model, gate: gate)
                .disabled(lock.isLocked)
                .accessibilityHidden(lock.isLocked)
                .safeAreaInset(edge: .top, spacing: 0) { passcodeNotice }
            if lock.isLocked {
                LockCover(message: lock.failure) { await lock.unlock() }
            } else if coversWhenInactive, scenePhase != .active {
                PrivacyCover()
            }
        }
        .environment(\.assistantImage, Image("AssistantAvatar"))
    }

    @ViewBuilder private var passcodeNotice: some View {
        if let notice = lock.passcodeNotice {
            Text(notice)
                .font(.footnote)
                .multilineTextAlignment(.center)
                .padding(8)
                .frame(maxWidth: .infinity)
                .background(.thinMaterial)
                .accessibilityIdentifier("passcode-notice")
        }
    }
}
