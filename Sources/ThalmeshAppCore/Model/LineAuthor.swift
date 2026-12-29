/// Who wrote a chat line.
public enum LineAuthor: Hashable, Sendable, Codable {
    /// The user, from this device or another of theirs.
    case me
    /// The agent or the assistant the chat is with.
    case them
    /// The host itself (a session started, a question was withdrawn).
    case host
}
