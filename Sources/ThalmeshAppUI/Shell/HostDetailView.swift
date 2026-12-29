import SwiftUI

/// One host: its address and state, and Remove for a paired host (after asking).
struct HostDetailView: View {
    let name: String
    let address: String
    let state: String
    /// Whether the hub CA is pinned, in words; nil for a host without a pairing.
    var hubCA: String?
    /// Forgets the host; nil for a host that cannot be removed, like the demo host.
    var remove: (() async -> Void)?
    @State private var confirmsRemove = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        List {
            Section {
                LabeledContent("Address", value: address)
                LabeledContent("State", value: state)
                if let hubCA {
                    LabeledContent("Trust", value: hubCA)
                }
            }
            if remove != nil {
                Section {
                    Button("Remove", role: .destructive) { confirmsRemove = true }
                        .frame(minHeight: Theme.target)
                        .accessibilityIdentifier("host-remove")
                }
            }
        }
        .navigationTitle(name)
        .confirmationDialog("Remove \(name)?", isPresented: $confirmsRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) {
                Task {
                    await remove?()
                    dismiss()
                }
            }
        } message: {
            Text("This device forgets the host and deletes its keys for it. Pair again to come back.")
        }
    }
}
