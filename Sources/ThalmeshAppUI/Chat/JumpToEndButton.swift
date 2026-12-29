import SwiftUI

/// The round button that brings a reader back to the end of the chat, with the count of lines that came
/// while they read.
struct JumpToEndButton: View {
    let missed: Int
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "arrow.down")
                .font(.headline)
                .foregroundStyle(Theme.accent)
                .frame(width: Theme.target, height: Theme.target)
                .background(Theme.panel, in: Circle())
                .overlay(Circle().strokeBorder(Theme.outline))
                .shadow(color: .black.opacity(0.15), radius: 4, y: 1)
                .overlay(alignment: .topTrailing) {
                    if missed > 0 {
                        Badge(count: missed)
                            .offset(x: 6, y: -6)
                    }
                }
        }
        .buttonStyle(.plain)
        .accessibilityLabel(missed > 0 ? "Jump to newest, \(missed) new" : "Jump to newest")
    }
}
