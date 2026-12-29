/// What a new reading means.
struct LegacyScrollVerdict: Equatable {
    var atEnd: Bool
    /// The content, the viewport or the inset changed: the app made it happen.
    var resized: Bool
    /// The end marker moved while all of those stood still: the user scrolled.
    var userMoved: Bool
}
