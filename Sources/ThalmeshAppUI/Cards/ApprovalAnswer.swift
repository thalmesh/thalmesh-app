/// What the approval gate answered.
public enum ApprovalAnswer: Sendable, Equatable {
    /// The user confirmed: the decision goes out.
    case confirmed
    /// The user dismissed the prompt; nothing to say, they can tap Allow again.
    case cancelled
    /// The device cannot confirm anyone (no passcode, biometry locked out, ...): the sentence for the user.
    case refused(String)
}
