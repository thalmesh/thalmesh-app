import Foundation
import ThalmeshAppCore

/// Builds the one model of the app. Until the Thalmesh adapter exists it always connects the demo host.
@MainActor
enum AppBootstrap {
    /// `-uiTesting`: the demo host answers fast and the app does not lock.
    static let isUITesting = ProcessInfo.processInfo.arguments.contains("-uiTesting")

    static func makeModel() -> AppModel {
        let model = AppModel(cache: MemoryLineCache())
        let demo = DemoHost(replyDelay: isUITesting ? .milliseconds(50) : .milliseconds(600))
        let summary = HostSummary(
            id: demo.id,
            name: "Demo host",
            detail: "Built into the app",
            state: .online(roundTripMs: nil))
        model.connect(demo, summary: summary)
        return model
    }
}
