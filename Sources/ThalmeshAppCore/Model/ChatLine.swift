import Foundation

/// One line of a chat.
public struct ChatLine: Hashable, Sendable, Identifiable, Codable {
    public let id: LineID
    public let chat: ChatID
    public var author: LineAuthor
    public var parts: [LinePart]
    /// When it was written, on the writer's clock.
    public var at: Date
    public var delivery: Delivery

    public init(id: LineID, chat: ChatID, author: LineAuthor, parts: [LinePart], at: Date, delivery: Delivery = .served) {
        self.id = id
        self.chat = chat
        self.author = author
        self.parts = parts
        self.at = at
        self.delivery = delivery
    }

    /// A line with one plain part.
    public init(id: LineID, chat: ChatID, author: LineAuthor, text: String, at: Date, delivery: Delivery = .served) {
        self.init(id: id, chat: chat, author: author, parts: [LinePart(text: text)], at: at, delivery: delivery)
    }

    /// All parts as one string, labels included; for previews and search.
    public var plainText: String {
        parts.map { part in
            if let label = part.label {
                return label + ": " + part.text
            }
            return part.text
        }
        .joined(separator: " ")
    }
}
