import SwiftUI
import ThalmeshAppCore

/// What sits under one of the user's own lines: where it is on its way, and for a failed or unsure line the
/// two ways on.
struct DeliveryFooter: View {
    let delivery: Delivery
    let retry: () -> Void
    let remove: () -> Void

    var body: some View {
        switch delivery {
        case .sending:
            note("Sending…", .secondary)
        case .sent:
            note("Sent", .secondary)
        case .served:
            EmptyView()
        case .failed(let reason):
            problem(reason)
        case .unsure:
            problem("May have arrived. Sending it again does not deliver it twice.")
        }
    }

    private func note(_ text: String, _ color: Color) -> some View {
        Text(text)
            .font(.caption)
            .foregroundStyle(color)
            .accessibilityHidden(true)  // the line's own label says it
    }

    private func problem(_ text: String) -> some View {
        VStack(alignment: .trailing, spacing: 4) {
            Text(text)
                .font(.caption)
                .foregroundStyle(Theme.problem)
                .multilineTextAlignment(.trailing)
            HStack(spacing: 8) {
                Button("Send again", action: retry)
                    .buttonStyle(CardButtonStyle(kind: .secondary))
                Button("Remove", action: remove)
                    .buttonStyle(CardButtonStyle(kind: .destructive))
            }
            .fixedSize(horizontal: true, vertical: false)
        }
    }
}
