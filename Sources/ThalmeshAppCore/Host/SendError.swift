/// Why a send did not go through.
public enum SendError: Error, Hashable, Sendable {
    /// The host refused it; the reason is for the user.
    case refused(String)
    /// The try ended without an answer; the line may have arrived.
    case noAnswer
    /// The host cannot be reached now.
    case offline
    /// The host cannot do this at all yet; the reason is for the user. Nothing was sent, so a card stays open.
    case unavailable(String)
}
