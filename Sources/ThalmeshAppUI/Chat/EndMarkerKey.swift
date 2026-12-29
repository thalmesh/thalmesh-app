import SwiftUI

/// What the transcript measures for the older systems' scroll reporting: the bottom edge of the end marker
/// in the list's own space and the height of the lines' stack. Each view sets its own part.
struct EndMarkerKey: PreferenceKey {
    struct Value: Equatable {
        var endMaxY: Double = .greatestFiniteMagnitude
        var contentHeight: Double = 0
    }

    static let defaultValue = Value()

    static func reduce(value: inout Value, nextValue: () -> Value) {
        let next = nextValue()
        if next.endMaxY != Value().endMaxY {
            value.endMaxY = next.endMaxY
        }
        if next.contentHeight != 0 {
            value.contentHeight = next.contentHeight
        }
    }
}
