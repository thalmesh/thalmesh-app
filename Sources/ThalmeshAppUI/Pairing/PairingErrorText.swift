import SwiftUI

/// Why a pairing step was refused, in the problem colour with a warning sign, so colour is not the only signal.
struct PairingErrorText: View {
    let text: String?

    var body: some View {
        if let text {
            Label(text, systemImage: "exclamationmark.triangle.fill")
                .font(.callout)
                .foregroundStyle(Theme.problem)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("pairing-error")
        }
    }
}
