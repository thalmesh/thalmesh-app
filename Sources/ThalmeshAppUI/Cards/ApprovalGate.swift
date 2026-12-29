/// What stands between the user's tap on Allow and the decision going out. The app's real gate asks for Face
/// ID; Deny never goes through it. A request outside the agent's folders is confirmed on the card first (it
/// names where it reaches), then goes through the gate once.
public protocol ApprovalGate: Sendable {
    /// Asks the user to confirm. `reason` is the request's one line for the system prompt.
    func confirm(reason: String) async -> ApprovalAnswer
}
