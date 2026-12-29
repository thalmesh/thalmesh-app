/// Where a chat's list stays. Only the user's own scrolling decides: when they leave the list at its end it
/// follows new content; when they leave it elsewhere it stays where they read. Nothing the app does changes
/// that: new lines, the user's own line coming back, a card shown, answered or growing, the keyboard. There
/// are no timers; the view reports what happened and makes the move this returns.
public struct ChatScrollKeeper: Hashable, Sendable {
    public typealias Mode = ChatScrollMode

    public private(set) var mode: Mode = .following
    /// Lines from the other side that came while the user read; shown on the jump-down button.
    public private(set) var missed = 0
    /// Moves in a row that landed short of the end.
    private var shortLandings = 0

    /// A move landing short is made again at most this often in a row, so a list that cannot reach its end
    /// (it is still measuring rows) does not loop.
    public static let maxShortLandings = 8

    public init() {}

    /// The user touched the list.
    public mutating func scrollBegan() {
        mode = .scrolling
        shortLandings = 0
    }

    /// The list came to rest after the user's scroll.
    public mutating func scrollEnded(atEnd: Bool) {
        if atEnd {
            mode = .following
            missed = 0
        } else {
            mode = .reading
        }
    }

    /// The content changed: lines came or changed, a card or the composer changed height, the keyboard moved.
    /// `newFromThem` counts new lines from the other side. Returns whether to move to the end.
    public mutating func contentChanged(newFromThem: Int = 0) -> Bool {
        switch mode {
        case .following:
            shortLandings = 0
            return true
        case .scrolling, .reading:
            missed += max(newFromThem, 0)
            return false
        }
    }

    /// Whether the jump-down button shows: the user is not following the end and either missed lines or is
    /// not at the end. It stays while they drag (`.scrolling`), so it does not flicker.
    public func showsJumpButton(atEnd: Bool) -> Bool {
        mode != .following && (missed > 0 || !atEnd)
    }

    /// The user sent a line: their own words always bring the end into view.
    public mutating func userSent() -> Bool {
        jumpToEnd()
    }

    /// The jump-down button. Returns whether to move (always).
    @discardableResult
    public mutating func jumpToEnd() -> Bool {
        mode = .following
        missed = 0
        shortLandings = 0
        return true
    }

    /// The list reports where an app-made move landed. Returns whether to move to the end again.
    public mutating func landed(atEnd: Bool) -> Bool {
        guard mode == .following, !atEnd else {
            shortLandings = 0
            return false
        }
        shortLandings += 1
        return shortLandings <= Self.maxShortLandings
    }
}
