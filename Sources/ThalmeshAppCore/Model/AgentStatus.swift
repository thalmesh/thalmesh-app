/// What an agent session is doing, as its host reports it.
public enum AgentStatus: String, Hashable, Sendable, Codable {
    case working
    case idle
    case waiting
    case done
    case failed
    case unknown
}
