import SwiftUI
import ThalmeshAppUI

/// The app's shell, or the first run screen while no host is paired, under the lock cover. On the iPhone a
/// privacy cover also hides it in the app switcher. The scene phase that drives the lock is read once, by the
/// app, not here: every window shows the same lock.
struct RootView: View {
    let session: AppSession
    let gate: ApprovalGate
    let lock: AppLock
    let coversWhenInactive: Bool
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            content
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
        .task { await session.load() }
    }

    @ViewBuilder private var content: some View {
        switch session.start {
        case nil:
            Color.clear
        case .firstRun:
            FirstRunView(
                service: session.pairing,
                resumes: session.resumesPairing,
                notice: session.problem,
                onPaired: { session.hostsChanged(count: 1) },
                onDemo: session.chooseDemo)
        case .demo, .paired:
            AppShell(
                model: session.model,
                gate: gate,
                pairing: session.pairing,
                demoHost: session.demoHostSetting
            ) { count in
                session.hostsChanged(count: count)
            }
        }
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
