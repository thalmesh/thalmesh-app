import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

@main
struct ThalmeshPhoneApp: App {
    @State private var model = AppBootstrap.makeModel()
    @State private var lock = AppLock(enabled: !AppBootstrap.isUITesting)
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(model: model, gate: gate, lock: lock, coversWhenInactive: true)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            lock.scenePhaseChanged(to: phase)
        }
    }

    private var gate: ApprovalGate {
        AppBootstrap.isUITesting ? AlwaysApprove() : BiometricApprovalGate()
    }
}
