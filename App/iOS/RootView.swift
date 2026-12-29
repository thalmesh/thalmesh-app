import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

/// The app's shell under the lock cover, and the privacy cover that hides it in the app switcher.
struct RootView: View {
    let model: AppModel
    let gate: ApprovalGate
    let lock: AppLock
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        ZStack {
            AppShell(model: model, gate: gate)
                .accessibilityHidden(lock.isLocked)
            if lock.isLocked {
                LockCover { await lock.unlock() }
            } else if scenePhase != .active {
                PrivacyCover()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            lock.scenePhaseChanged(to: phase)
        }
        .task {
            if lock.isLocked {
                _ = await lock.unlock()
            }
        }
    }
}
