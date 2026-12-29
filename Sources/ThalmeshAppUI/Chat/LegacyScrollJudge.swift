/// Tells the user's scrolling from the app's changes where the system gives no scroll phase. The end marker
/// moves whenever the content grows, the keyboard comes or a row is measured; only a move with the content,
/// the viewport and the inset unchanged is the user's. A move the app asked for (scrolling to the end) is
/// the app's too: `appMoved()` tells the judge to take the next such move as that.
struct LegacyScrollJudge: Equatable {
    private var last: LegacyScrollReading?
    private var appMovePending = false

    /// The app asked the list to move.
    mutating func appMoved() {
        appMovePending = true
    }

    mutating func judge(_ reading: LegacyScrollReading) -> LegacyScrollVerdict {
        defer { last = reading }
        guard let last else {
            return LegacyScrollVerdict(atEnd: reading.atEnd, resized: false, userMoved: false)
        }
        let resized = last.contentHeight != reading.contentHeight
            || last.viewport != reading.viewport
            || last.bottomInset != reading.bottomInset
        let moved = !resized && last.endMaxY != reading.endMaxY
        // The app only ever moves the list to its end: a move that lands elsewhere is the user's.
        let byApp = moved && appMovePending && reading.atEnd
        if moved {
            appMovePending = false
        }
        return LegacyScrollVerdict(atEnd: reading.atEnd, resized: resized, userMoved: moved && !byApp)
    }
}
