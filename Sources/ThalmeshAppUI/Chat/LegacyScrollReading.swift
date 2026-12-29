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
