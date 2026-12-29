import SwiftUI

/// The message field and the round send button. It stays visible whatever card is shown above it.
struct ChatComposer: View {
    let title: String
    /// Returns whether the message went on its way; if not, the text stays in the field.
    let onSend: (String) -> Bool
    @State private var text = ""

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var body: some View {
        HStack(alignment: .bottom, spacing: 8) {
            TextField("Message \(title)", text: $text, axis: .vertical)
                .lineLimit(1...5)
                .textFieldStyle(.plain)
                .padding(.horizontal, 16)
                .padding(.vertical, 11)
                .frame(minHeight: Theme.target)
                .background(Theme.panel, in: RoundedRectangle(cornerRadius: 22))
                .overlay(RoundedRectangle(cornerRadius: 22).strokeBorder(Theme.outline))
                .onSubmit(send)
                .accessibilityIdentifier("composer")
            Button(action: send) {
                Image(systemName: "arrow.up")
                    .font(.headline)
                    .foregroundStyle(Theme.onAccent)
                    .frame(width: Theme.target, height: Theme.target)
                    .background(Theme.accent.opacity(canSend ? 1 : 0.35), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(!canSend)
            .accessibilityLabel("Send")
            .accessibilityIdentifier("composer-send")
        }
        .padding(.horizontal, 10)
    }

    private func send() {
        guard canSend else {
            return
        }
        if onSend(text) {
            text = ""
        }
    }
}
