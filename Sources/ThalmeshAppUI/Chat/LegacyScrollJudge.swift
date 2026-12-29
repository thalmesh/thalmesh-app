/// What the older systems' scroll reporting measures at one moment, in points.
struct LegacyScrollReading: Equatable {
    /// The bottom edge of the end marker, in the list's own space (it moves with the scroll offset).
    var endMaxY: Double
    /// The height of the lines' stack; it does not move with the scroll offset.
    var contentHeight: Double
    /// The height of the scroll view.
    var viewport: Double
    /// The height the composer and card cover at the bottom.
    var bottomInset: Double

    var atEnd: Bool {
        endMaxY - (viewport - bottomInset) <= ChatScrollMetrics.endTolerance
    }
}

/// What a new reading means.
struct LegacyScrollVerdict: Equatable {
    var atEnd: Bool
    /// The content, the viewport or the inset changed: the app made it happen.
    var resized: Bool
    /// The end marker moved while all of those stood still: the user scrolled.
    var userMoved: Bool
}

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
        let byApp = moved && appMovePending
        if moved {
            appMovePending = false
        }
        return LegacyScrollVerdict(atEnd: reading.atEnd, resized: resized, userMoved: moved && !byApp)
    }
}
