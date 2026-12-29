import SwiftUI
import ThalmeshAppCore

/// Builds an `AppModel` connected to the in-app demo host and hands it to `content`; for previews. The
/// content is made only once the host is connected, so a screen that reads its link when it appears finds it.
struct DemoModelView<Content: View>: View {
    @State private var model = AppModel(cache: MemoryLineCache())
    @State private var connected = false
    @ViewBuilder let content: (AppModel) -> Content

    var body: some View {
        Group {
            if connected {
                content(model)
            } else {
                Color.clear
            }
        }
        .task {
            let host = DemoHost()
            model.connect(
                host,
                summary: HostSummary(
                    id: host.id, name: "Demo host", detail: "Lives in this app", state: .connecting))
            connected = true
        }
    }
}
