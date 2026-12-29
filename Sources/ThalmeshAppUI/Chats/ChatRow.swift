import SwiftUI
import ThalmeshAppCore

/// A row of the chats list: avatar, title, one line of preview, the time, and a badge when the chat waits on
/// the user (attention) or has unread lines (accent).
struct ChatRow: View {
    let chat: ChatSummary
    let now: Date

    var body: some View {
        HStack(spacing: 12) {
            Avatar(title: chat.title, chat: chat.id)
            VStack(alignment: .leading, spacing: 2) {
                Text(chat.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(chat.preview)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            VStack(alignment: .trailing, spacing: 4) {
                if let at = chat.lastActivity {
                    Text(ChatTime.listLabel(for: at, now: now))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                badge
            }
        }
        .frame(minHeight: Theme.target)
        .contentShape(Rectangle())
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Self.accessibilityText(for: chat))
    }

    @ViewBuilder private var badge: some View {
        if let waiting = chat.waiting {
            Badge(count: waiting.badgeCount, attention: true)
        } else if chat.unread > 0 {
            Badge(count: chat.unread)
        }
    }

    /// Title, what it waits for, preview, and the unread count when there is one.
    nonisolated static func accessibilityText(for chat: ChatSummary) -> String {
        var parts = [chat.title]
        switch chat.waiting {
        case .question:
            parts.append("asks a question")
        case .permission:
            parts.append("asks for permission")
        case nil:
            break
        }
        if !chat.preview.isEmpty {
            parts.append(chat.preview)
        }
        if chat.unread > 0 {
            parts.append("\(chat.unread) unread")
        }
        return parts.joined(separator: ", ")
    }
}
