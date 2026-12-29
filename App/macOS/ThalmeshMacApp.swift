import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

@main
struct ThalmeshMacApp: App {
    @State private var model = AppBootstrap.makeModel()

    var body: some Scene {
        WindowGroup {
            AppShell(model: model, gate: BiometricApprovalGate())
                .frame(minWidth: 480, minHeight: 360)
        }
        Settings {
            HostsSettingsView(model: model)
                .frame(minWidth: 420, minHeight: 280)
        }
    }
}
