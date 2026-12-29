/// What stands between the user's tap on Allow and the decision going out. The app's real gate asks for Face
/// ID (and twice for a request outside the agent's folders); Deny never goes through it.
public protocol ApprovalGate: Sendable {
    /// Returns whether the user confirmed. `reason` is the request's one line for the system prompt.
    func confirm(reason: String, twice: Bool) async -> Bool
}
