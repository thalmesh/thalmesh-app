import SwiftUI
import ThalmeshAppCore

/// One line of a chat: the user's in a tinted bubble on the trailing side, the other side's in a panel on the
/// leading side, the host's as small centred text. VoiceOver reads who wrote a line before its words.
struct ChatLineView: View {
    let line: ChatLine
    /// The other side's name, read out before their lines.
    let speaker: String
    let retry: () -> Void
    let remove: () -> Void

    var body: some View {
        switch line.author {
        case .host:
            Text(line.plainText)
                .font(.caption)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        case .me:
            VStack(alignment: .trailing, spacing: 4) {
                bubble(fill: Theme.mine, text: Theme.onMine)
                    .opacity(line.delivery.isPending ? 0.6 : 1)
                    .accessibilityLabel("You: " + line.plainText + spokenDelivery)
                DeliveryFooter(delivery: line.delivery, retry: retry, remove: remove)
            }
            .frame(maxWidth: .infinity, alignment: .trailing)
            .padding(.leading, 40)
        case .them:
            bubble(fill: Theme.panel, text: .primary)
                .accessibilityLabel(speaker + ": " + line.plainText)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.trailing, 40)
        }
    }

    private func bubble(fill: Color, text: Color) -> some View {
        LinePartsView(parts: line.parts)
            .foregroundStyle(text)
            .padding(.horizontal, 14)
            .padding(.vertical, 10)
            .background(fill, in: RoundedRectangle(cornerRadius: 18))
            .accessibilityElement(children: .combine)
    }

    /// The delivery state for VoiceOver; a problem is read from the footer, which has its buttons.
    private var spokenDelivery: String {
        switch line.delivery {
        case .sending:
            return ". Sending"
        case .sent:
            return ". Sent"
        case .served, .failed, .unsure:
            return ""
        }
    }
}
