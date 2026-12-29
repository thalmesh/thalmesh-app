import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

@main
struct ThalmeshPhoneApp: App {
    @State private var model = AppBootstrap.makeModel()
    @State private var lock = AppLock(enabled: !AppBootstrap.isUITesting)

    var body: some Scene {
        WindowGroup {
            RootView(model: model, gate: gate, lock: lock)
        }
    }

    private var gate: ApprovalGate {
        AppBootstrap.isUITesting ? AlwaysApprove() : BiometricApprovalGate()
    }
}
