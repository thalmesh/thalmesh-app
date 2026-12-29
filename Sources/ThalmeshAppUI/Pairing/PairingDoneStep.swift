import SwiftUI
import ThalmeshAppCore

/// The last screen: the host is paired.
struct PairingDoneStep: View {
    let host: PairedHostItem
    let done: () -> Void

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 44))
                .foregroundStyle(Theme.ok)
                .accessibilityHidden(true)
            Text("Connected to \(host.scope)")
                .font(.title2.weight(.semibold))
                .multilineTextAlignment(.center)
            Text("\(host.address) · \(host.stateText)\n\(host.hubCAText)")
                .font(.callout)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Button("Done", action: done)
                .buttonStyle(CardButtonStyle(kind: .primary))
                .accessibilityIdentifier("pairing-done")
        }
        .frame(maxWidth: .infinity)
    }
}
