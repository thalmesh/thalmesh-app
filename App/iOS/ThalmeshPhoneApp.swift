import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

@main
struct ThalmeshPhoneApp: App {
    @State private var session = AppSession()
    @State private var lock = AppLock(enabled: !AppBootstrap.isUITesting)
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(session: session, gate: gate, lock: lock, coversWhenInactive: true)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            lock.scenePhaseChanged(to: phase)
            meshFollows(phase)
        }
    }

    /// The mesh closes in the background, under a background task so it can finish, and opens in the foreground.
    /// Inactive (the app switcher, a call banner) changes nothing.
    private func meshFollows(_ phase: ScenePhase) {
        switch phase {
        case .background:
            BackgroundWork.run { await session.suspendMesh() }
        case .active:
            Task { await session.resumeMesh() }
        default:
            break
        }
    }

    private var gate: ApprovalGate {
        AppBootstrap.isUITesting ? AlwaysApprove() : BiometricApprovalGate()
    }
}
