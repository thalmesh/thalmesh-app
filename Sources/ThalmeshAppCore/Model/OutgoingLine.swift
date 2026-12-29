import Foundation

/// A line the user sends. `id` is made once, when the line is drafted, and every try carries it.
public struct OutgoingLine: Hashable, Sendable {
    public let id: LineID
    public let chat: ChatID
    public let text: String
    public let writtenAt: Date

    public init(id: LineID = .fresh(), chat: ChatID, text: String, writtenAt: Date = Date()) {
        self.id = id
        self.chat = chat
        self.text = text
        self.writtenAt = writtenAt
    }
}
