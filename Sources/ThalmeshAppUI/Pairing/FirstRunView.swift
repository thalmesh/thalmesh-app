import SwiftUI
import ThalmeshAppCore

/// The first screen while no host is paired: one job, pairing with a host, and a way to look around with the
/// demo host instead. `resumes` opens the pairing at once, for a pairing that was in progress before a restart;
/// `notice` says why the paired hosts could not be read.
public struct FirstRunView: View {
    private let service: any PairingService
    private let notice: String?
    private let onPaired: () -> Void
    private let onDemo: () -> Void
    @State private var isPairing: Bool

    public init(
        service: any PairingService,
        resumes: Bool,
        notice: String? = nil,
        onPaired: @escaping () -> Void,
        onDemo: @escaping () -> Void
    ) {
        self.service = service
        self.notice = notice
        self.onPaired = onPaired
        self.onDemo = onDemo
        _isPairing = State(initialValue: resumes)
    }

    public var body: some View {
        VStack(spacing: 20) {
            Spacer(minLength: 0)
            logo
            Text("Connect to a host")
                .font(.title.weight(.semibold))
                .multilineTextAlignment(.center)
            Text(Self.text(isHardwareBacked: service.isHardwareBacked))
                .font(.body)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            PairingErrorText(text: notice)
            Spacer(minLength: 0)
            Button("Pair with a host") { isPairing = true }
                .buttonStyle(CardButtonStyle(kind: .primary))
                .accessibilityIdentifier("first-run-pair")
            Button("Look around with a demo host", action: onDemo)
                .font(.subheadline)
                .frame(minHeight: Theme.target)
                .accessibilityIdentifier("first-run-demo")
        }
        .padding(32)
        .frame(maxWidth: 480)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .tint(Theme.accent)
        .sheet(isPresented: $isPairing) {
            PairingFlowView(service: service) { host in
                isPairing = false
                if host != nil {
                    onPaired()
                }
            }
        }
    }

    private var logo: some View {
        Image(systemName: "point.3.connected.trianglepath.dotted")
            .font(.system(size: 40, weight: .semibold))
            .foregroundStyle(Theme.onAccent)
            .frame(width: 96, height: 96)
            .background(Theme.accent, in: Circle())
            .accessibilityHidden(true)
    }

    /// The promise about the key, true to where this device keeps it.
    static func text(isHardwareBacked: Bool) -> String {
        #if os(iOS)
        let device = "phone"
        #else
        let device = "Mac"
        #endif
        let place = isHardwareBacked ? "the Secure Enclave" : "this device's keychain"
        return "Connect this \(device) to a Thalmesh host. It creates its own key and keeps it in \(place)."
    }
}
