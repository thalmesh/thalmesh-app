/// What the outbox did with a message handed to it.
public enum MeshSendOutcome: Hashable, Sendable {
    /// Filed: the outbox resends it until the destination acks it, also across a dropped link.
    case accepted
    /// Not filed, for this reason (for the user), e.g. the node left the scope or has no key to seal to.
    case refused(String)
}
