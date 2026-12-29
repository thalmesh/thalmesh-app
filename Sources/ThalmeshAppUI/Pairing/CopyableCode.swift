import SwiftUI
#if canImport(UIKit)
import UIKit
import UniformTypeIdentifiers
#elseif canImport(AppKit)
import AppKit
#endif

/// A long code to hand to the host: monospace and selectable, with Copy and Share buttons. A copy stays on this
/// device (no Universal Clipboard) and, on the iPhone, leaves the pasteboard after five minutes.
struct CopyableCode: View {
    let text: String
    /// Names the code for VoiceOver and UI tests, e.g. "commitment".
    let name: String
    @State private var copied = false

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(text)
                .font(.footnote.monospaced())
                .textSelection(.enabled)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(12)
                .background(Theme.panelQuiet, in: RoundedRectangle(cornerRadius: 10))
                .accessibilityLabel("The \(name), \(text.count) characters, starting \(String(text.prefix(6)))")
                .accessibilityIdentifier("\(name)-text")
            HStack(spacing: 10) {
                Button(copied ? "Copied" : "Copy") { copy() }
                    .buttonStyle(CardButtonStyle(kind: .secondary))
                    .accessibilityIdentifier("\(name)-copy")
                ShareLink(item: text) {
                    Text("Share")
                }
                .buttonStyle(CardButtonStyle(kind: .secondary))
            }
        }
        .task(id: copied) {
            guard copied else {
                return
            }
            try? await Task.sleep(for: .seconds(2))
            copied = false
        }
    }

    private func copy() {
        #if canImport(UIKit)
        UIPasteboard.general.setItems(
            [[UTType.plainText.identifier: text]],
            options: [.localOnly: true, .expirationDate: Date().addingTimeInterval(5 * 60)])
        #elseif canImport(AppKit)
        let pasteboard = NSPasteboard.general
        _ = pasteboard.prepareForNewContents(with: .currentHostOnly)
        pasteboard.setString(text, forType: .string)
        #endif
        copied = true
    }
}
