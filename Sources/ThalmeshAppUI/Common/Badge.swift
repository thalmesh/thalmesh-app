import SwiftUI

/// A count in a capsule. Attention for something that waits on the user, accent for unread lines.
struct Badge: View {
    let count: Int
    var attention = false

    var body: some View {
        Text(count, format: .number)
            .font(.caption.weight(.semibold))
            .monospacedDigit()
            .foregroundStyle(attention ? Theme.onAttention : Theme.onAccent)
            .padding(.horizontal, 7)
            .frame(minWidth: 22, minHeight: 22)
            .background(attention ? Theme.attention : Theme.accent, in: Capsule())
            .accessibilityHidden(true)
    }
}
