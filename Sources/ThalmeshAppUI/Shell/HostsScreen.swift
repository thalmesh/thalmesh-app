import SwiftUI
import ThalmeshAppCore

/// The Hosts tab: the hosts with their state in words, each opening its page; pairing with another host; and
/// what this phone does on its own.
struct HostsScreen: View {
    let model: AppModel
    @State private var paired: PairedHosts
    @State private var isPairing = false

    init(model: AppModel, pairing: any PairingService) {
        self.model = model
        _paired = State(initialValue: PairedHosts(service: pairing))
    }

    var body: some View {
        let now = Date()
        NavigationStack {
            List {
                Section("Connected") {
                    liveHosts(now)
                    pairedHosts
                    if model.hosts.isEmpty, paired.items.isEmpty {
                        Text("No hosts yet.")
                            .foregroundStyle(.secondary)
                    }
                    PairingErrorText(text: paired.error)
                }
                Section("Add") {
                    Button { isPairing = true } label: {
                        HostRow(name: "Pair with a host", detail: "Paste the codes from the host's pairing command")
                    }
                    .accessibilityIdentifier("hosts-pair")
                }
                Section("This phone") {
                    LabeledContent("Lock after", value: "\(Int(LockPolicy.defaultAwayLimit / 60)) min away")
                        .frame(minHeight: Theme.target)
                }
            }
            .navigationTitle("Hosts")
        }
        .task { await paired.reload() }
        .sheet(isPresented: $isPairing) {
            PairingFlowView(service: paired.service) { _ in
                isPairing = false
                Task { await paired.reload() }
            }
        }
    }

    private func liveHosts(_ now: Date) -> some View {
        ForEach(model.hosts.values.sorted { $0.name < $1.name }) { host in
            let state = HostStatusText.text(for: host.state, now: now)
            NavigationLink {
                HostDetailView(name: host.name, address: host.detail, state: state)
            } label: {
                HostRow(
                    name: host.name,
                    detail: "\(host.detail) · \(state)",
                    dot: HostStatusText.color(for: host.state))
            }
        }
    }

    private var pairedHosts: some View {
        ForEach(paired.items) { host in
            NavigationLink {
                HostDetailView(name: host.scope, address: host.address, state: host.stateText, hubCA: host.hubCAText) {
                    await paired.remove(host)
                }
            } label: {
                HostRow(name: host.scope, detail: "\(host.address) · \(host.stateText)")
            }
        }
    }
}
