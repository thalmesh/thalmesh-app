import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

@main
struct ThalmeshMacApp: App {
    @State private var model = AppBootstrap.makeModel()
    @State private var lock = AppLock(enabled: !AppBootstrap.isUITesting, awayStartsWhenInactive: true)
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(model: model, gate: BiometricApprovalGate(), lock: lock, coversWhenInactive: false)
                .frame(minWidth: 480, minHeight: 360)
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            lock.scenePhaseChanged(to: phase)
        }
        Settings {
            HostsSettingsView(model: model)
                .frame(minWidth: 420, minHeight: 280)
        }
    }
}
