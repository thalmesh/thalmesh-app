import SwiftUI
import ThalmeshAppCore

/// The connected hosts with their state in words. The full screen (pairing, removing) comes later.
struct HostsListView: View {
    let model: AppModel

    var body: some View {
        let now = Date()
        List(model.hosts.values.sorted { $0.name < $1.name }) { host in
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(host.name)
                        .font(.headline)
                    Text(host.detail)
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                Spacer(minLength: 8)
                StatusDot(color: HostStatusText.color(for: host.state))
                Text(HostStatusText.text(for: host.state, now: now))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .frame(minHeight: Theme.target)
            .accessibilityElement(children: .combine)
        }
    }
}
