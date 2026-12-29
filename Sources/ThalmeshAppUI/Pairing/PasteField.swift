import SwiftUI

/// Where the user pastes what the host printed: a Paste button and a text editor to type or correct it. The
/// system's paste button reads the pasteboard only when tapped, so the system never asks for permission.
struct PasteField: View {
    let title: String
    /// Names the field for UI tests, e.g. "challenge" gives "challenge-input".
    let name: String
    @Binding var text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title)
                    .font(.subheadline.weight(.semibold))
                Spacer(minLength: 8)
                PasteButton(payloadType: String.self) { strings in
                    if let first = strings.first {
                        text = first
                    }
                }
                .labelStyle(.titleAndIcon)
                .frame(minHeight: Theme.target)
            }
            TextEditor(text: $text)
                .font(.footnote.monospaced())
                .autocorrectionDisabled()
                #if os(iOS)
                .textInputAutocapitalization(.never)
                #endif
                .frame(minHeight: 88)
                .padding(6)
                .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(Theme.outline))
                .accessibilityLabel(title)
                .accessibilityIdentifier("\(name)-input")
        }
    }
}
