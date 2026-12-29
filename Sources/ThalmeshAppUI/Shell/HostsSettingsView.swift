import SwiftUI
import ThalmeshAppCore

/// The hosts for a Mac's Settings window: the connected hosts with their state in words. The app puts it in
/// a `Settings` scene.
public struct HostsSettingsView: View {
    private let model: AppModel

    public init(model: AppModel) {
        self.model = model
    }

    public var body: some View {
        HostsListView(model: model)
            .frame(minWidth: 420, minHeight: 240)
    }
}
