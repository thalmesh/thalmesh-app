import SwiftUI

/// "2 hosts" with a dot, at the trailing end of the chats list's title bar. The dot is green with at least one
/// host online, red with none; the count says how many.
struct HostsPill: View {
    let online: Int

    var body: some View {
        HStack(spacing: 6) {
            StatusDot(color: online > 0 ? Theme.ok : Theme.problem)
            Text(online == 1 ? "1 host" : "\(online) hosts")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 4)
        .background(Theme.panelQuiet, in: Capsule())
        .accessibilityElement(children: .combine)
        .accessibilityLabel(online == 1 ? "1 host online" : "\(online) hosts online")
    }
}
