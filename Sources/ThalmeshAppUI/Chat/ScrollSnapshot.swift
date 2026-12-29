/// What the modern scroll reporting watches.
struct ScrollSnapshot: Equatable, Sendable {
    var atEnd: Bool
    var viewportHeight: Double
    /// Grows as the lazy list draws and measures rows.
    var contentHeight: Double
    /// The height the bar under the list (composer, card, keyboard) covers.
    var bottomInset: Double
}
