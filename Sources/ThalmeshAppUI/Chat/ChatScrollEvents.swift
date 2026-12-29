/// What the chat's scroll view tells the screen, whichever way it learns it (scroll phases on iOS 18 and
/// macOS 15, measuring on the older systems). The screen passes these to the `ChatScrollKeeper`.
struct ChatScrollEvents {
    /// The user put a finger on the list or started a glide.
    var userBegan: () -> Void
    /// The user's scroll came to rest.
    var userEnded: (_ atEnd: Bool) -> Void
    /// Where the list is after any geometry change.
    var position: (_ atEnd: Bool) -> Void
    /// The visible area or the content changed size (keyboard, card, composer, a row measured).
    var resized: () -> Void
}
