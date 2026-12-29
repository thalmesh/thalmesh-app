import SwiftUI

/// Steps 3 to 5: shows the request and the six-digit code, then takes the bundle the approver prints once the
/// codes matched.
struct PairingCodeStep: View {
    let flow: PairingFlow
    let request: String
    let code: String
    /// Abandons the pairing when the codes do not match.
    let mismatch: () -> Void
    @State private var bundle = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("On the host, run `thalmesh-id approve finish` with this request.")
                .font(.callout)
            CopyableCode(text: request, name: "request")
            codeBox
            Text("The host shows a code too. Continue only if both codes match, then paste what it prints "
                + "after approving.")
                .font(.callout)
            PasteField(title: "Approval from the host", name: "bundle", text: $bundle)
            PairingErrorText(text: flow.error)
            Button("Connect") {
                Task { await flow.paste(bundle: bundle) }
            }
            .buttonStyle(CardButtonStyle(kind: .primary))
            .disabled(flow.isWorking || bundle.isEmpty)
            .accessibilityIdentifier("bundle-continue")
            Button("Codes don't match", action: mismatch)
                .buttonStyle(CardButtonStyle(kind: .destructive))
                .disabled(flow.isWorking)
                .accessibilityIdentifier("codes-mismatch")
        }
    }

    private var codeBox: some View {
        VStack(spacing: 4) {
            Text("Code on this device")
                .font(.caption)
                .foregroundStyle(.secondary)
            Text(Self.grouped(code))
                .font(.largeTitle.monospacedDigit().weight(.semibold))
                .textSelection(.enabled)
        }
        .frame(maxWidth: .infinity)
        .padding(12)
        .background(Theme.panelQuiet, in: RoundedRectangle(cornerRadius: 14))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Code on this device: \(code.map(String.init).joined(separator: " "))")
        .accessibilityIdentifier("pairing-code")
    }

    /// "123456" as "123 456", easier to compare.
    static func grouped(_ code: String) -> String {
        guard code.count == 6 else {
            return code
        }
        return code.prefix(3) + " " + code.suffix(3)
    }
}
