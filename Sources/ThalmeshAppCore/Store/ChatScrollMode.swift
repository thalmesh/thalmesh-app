/// Where a chat's list stays; see `ChatScrollKeeper`.
public enum ChatScrollMode: Hashable, Sendable {
    /// The list keeps its end in view.
    case following
    /// The user has the list in hand (dragging or gliding); nothing moves it.
    case scrolling
    /// The user left the list away from its end; it stays there.
    case reading
}
