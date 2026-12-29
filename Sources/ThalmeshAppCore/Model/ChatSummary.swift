import Foundation

/// A row of the chats list.
public struct ChatSummary: Hashable, Sendable, Identifiable, Codable {
    public let id: ChatID
    /// The agent's or the assistant's name.
    public var title: String
    /// The newest line or what the chat waits for, one line.
    public var preview: String
    public var lastActivity: Date?
    public var status: AgentStatus
    /// Set while the chat waits on the user.
    public var waiting: WaitReason?
    /// Lines from the other side the user has not seen.
    public var unread: Int

    public init(
        id: ChatID,
        title: String,
        preview: String = "",
        lastActivity: Date? = nil,
        status: AgentStatus = .unknown,
        waiting: WaitReason? = nil,
        unread: Int = 0
    ) {
        self.id = id
        self.title = title
        self.preview = preview
        self.lastActivity = lastActivity
        self.status = status
        self.waiting = waiting
        self.unread = unread
    }

    public var isAssistant: Bool { id.isAssistant }
}
