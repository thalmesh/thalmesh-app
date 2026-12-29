import Foundation

/// The chats list in its three parts: the assistant first, then the chats that wait on the user, then the
/// rest by recency. Chats from all hosts are merged.
public struct ChatSections: Hashable, Sendable {
    public var assistant: [ChatSummary]
    public var waiting: [ChatSummary]
    public var earlier: [ChatSummary]

    public init(_ chats: [ChatSummary]) {
        let newestFirst = chats.sorted(by: ChatSections.newerFirst)
        assistant = newestFirst.filter(\.isAssistant)
        waiting = newestFirst.filter { !$0.isAssistant && $0.waiting != nil }
        earlier = newestFirst.filter { !$0.isAssistant && $0.waiting == nil }
    }

    /// All rows in display order.
    public var ordered: [ChatSummary] { assistant + waiting + earlier }

    /// Newest activity first; chats without any activity last, by title; ties by id so the order is stable.
    static func newerFirst(_ a: ChatSummary, _ b: ChatSummary) -> Bool {
        switch (a.lastActivity, b.lastActivity) {
        case let (x?, y?) where x != y:
            return x > y
        case (.some, nil):
            return true
        case (nil, .some):
            return false
        default:
            let byTitle = a.title.localizedStandardCompare(b.title)
            if byTitle != .orderedSame {
                return byTitle == .orderedAscending
            }
            return a.id.description < b.id.description
        }
    }
}
