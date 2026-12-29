import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

@main
struct ThalmeshMacApp: App {
    @State private var model = AppBootstrap.makeModel()

    var body: some Scene {
        WindowGroup {
            AppShell(model: model)
                .frame(minWidth: 480, minHeight: 360)
        }
        Settings {
            Text("Settings will live here.")
                .padding(40)
        }
    }
}
