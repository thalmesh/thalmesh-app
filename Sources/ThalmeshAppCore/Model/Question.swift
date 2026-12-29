import Foundation

/// An open question from an agent: one or more items, answered together.
public struct Question: Hashable, Sendable, Identifiable, Codable {
    public let id: String
    public let chat: ChatID
    /// The agent's name.
    public var asker: String
    public var items: [QuestionItem]
    public var openedAt: Date

    public init(id: String, chat: ChatID, asker: String, items: [QuestionItem], openedAt: Date) {
        self.id = id
        self.chat = chat
        self.asker = asker
        self.items = items
        self.openedAt = openedAt
    }
}
