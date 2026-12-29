import SwiftUI

/// Step 2: shows the commitment for the host's approver and takes the challenge it prints.
struct PairingCommitmentStep: View {
    let flow: PairingFlow
    let commitment: String
    @State private var challenge = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("On the host, run `thalmesh-id approve begin` with this code and paste what it prints.")
                .font(.callout)
            CopyableCode(text: commitment, name: "commitment")
            PasteField(title: "Challenge from the host", name: "challenge", text: $challenge)
            PairingErrorText(text: flow.error)
            Button("Continue") {
                Task { await flow.paste(challenge: challenge) }
            }
            .buttonStyle(CardButtonStyle(kind: .primary))
            .disabled(flow.isWorking || challenge.isEmpty)
            .accessibilityIdentifier("challenge-continue")
        }
    }
}
