import SwiftUI

/// The Things tab until hosts share tasks with the app: an empty state.
struct ThingsPlaceholderView: View {
    var body: some View {
        NavigationStack {
            ContentUnavailableView(
                "Nothing here yet",
                systemImage: "checklist",
                description: Text("Hosts do not share tasks with this app yet."))
                .navigationTitle("Things")
        }
    }
}
