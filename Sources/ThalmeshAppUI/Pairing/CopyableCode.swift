import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// A long code to hand to the host: monospace and selectable, with Copy and Share buttons.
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
                .accessibilityLabel("The \(name)")
                .accessibilityValue(text)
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
    }

    private func copy() {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.clearContents()
        NSPasteboard.general.setString(text, forType: .string)
        #endif
        copied = true
    }
}
