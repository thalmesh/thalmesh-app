import SwiftUI
import ThalmeshAppCore

/// The Hosts tab for now: the connected hosts with their state in words.
struct HostsPlaceholderView: View {
    let model: AppModel

    var body: some View {
        NavigationStack {
            HostsListView(model: model)
                .listStyle(.plain)
                .navigationTitle("Hosts")
        }
    }
}
