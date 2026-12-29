/// One conversation: the assistant's single thread, or one agent session on a host.
public struct ChatID: Hashable, Sendable, Codable, CustomStringConvertible {
    public let host: HostID
    /// The session on that host; empty for the assistant's thread.
    public let session: String

    public init(host: HostID, session: String) {
        self.host = host
        self.session = session
    }

    /// The assistant's one thread on a host.
    public static func assistant(on host: HostID) -> ChatID {
        ChatID(host: host, session: "")
    }

    public var isAssistant: Bool { session.isEmpty }

    public var description: String {
        host.rawValue + "/" + (isAssistant ? "assistant" : session)
    }
}
