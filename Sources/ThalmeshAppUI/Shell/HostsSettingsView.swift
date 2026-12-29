import SwiftUI
import ThalmeshAppCore

/// The hosts for a Mac's Settings window: the hosts with their state in words, Remove for each paired host
/// (after asking), and Add host to pair with another. The app puts it in a `Settings` scene.
public struct HostsSettingsView: View {
    private let model: AppModel
    @State private var paired: PairedHosts
    @State private var isPairing = false
    @State private var removing: PairedHostItem?
    private let demoHost: Binding<Bool>?

    /// `onHostsChanged` hears how many hosts are paired after each change. `demoHost`, when given, is "Show the
    /// demo host" next to the paired hosts.
    public init(
        model: AppModel,
        pairing: any PairingService,
        demoHost: Binding<Bool>? = nil,
        onHostsChanged: @escaping (Int) -> Void = { _ in }
    ) {
        self.model = model
        self.demoHost = demoHost
        _paired = State(initialValue: PairedHosts(service: pairing, onChange: onHostsChanged))
    }

    public var body: some View {
        let now = Date()
        VStack(alignment: .leading, spacing: 12) {
            List {
                ForEach(PairedHostStatus.unpaired(model, paired: paired.items)) { host in
                    let state = HostStatusText.text(for: host.state, now: now)
                    HostRow(
                        name: host.name,
                        detail: "\(host.detail) · \(state)",
                        dot: HostStatusText.color(for: host.state))
                }
                ForEach(paired.items) { host in
                    let state = PairedHostStatus.text(host, in: model, now: now)
                    HStack {
                        HostRow(
                            name: host.scope,
                            detail: "\(host.address) · \(state) · \(host.hubCAText)",
                            dot: PairedHostStatus.dot(host, in: model))
                        Button("Remove") { removing = host }
                            .accessibilityLabel("Remove \(host.scope)")
                            .accessibilityIdentifier("host-remove-\(host.scope)")
                    }
                }
            }
            PairingErrorText(text: paired.error)
            HStack {
                if let demoHost {
                    Toggle("Show the demo host", isOn: demoHost)
                        .accessibilityIdentifier("hosts-show-demo")
                }
                Spacer()
                Button("Add host") { isPairing = true }
                    .accessibilityIdentifier("hosts-add")
            }
        }
        .padding()
        .frame(minWidth: 420, minHeight: 240)
        .task { await paired.reload() }
        .sheet(isPresented: $isPairing) {
            PairingFlowView(service: paired.service) { _ in
                isPairing = false
                Task { await paired.reload() }
            }
        }
        .confirmationDialog(
            "Remove \(removing?.scope ?? "")?",
            isPresented: Binding { removing != nil } set: { if !$0 { removing = nil } },
            presenting: removing
        ) { host in
            Button("Remove", role: .destructive) {
                Task { await paired.remove(host) }
            }
        } message: { _ in
            Text("This Mac forgets the host and deletes its keys for it. Pair again to come back.")
        }
    }
}
