import SwiftUI

/// Starts a scroll view at its bottom. Where the system allows (iOS 18, macOS 15) only the starting offset
/// is anchored, so lines added at the top ("Load earlier") or the bottom do not move a reader; the older
/// systems anchor the size changes as well, and the screen's scroll keeper steers there.
struct InitialBottomAnchor: ViewModifier {
    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content.defaultScrollAnchor(.bottom, for: .initialOffset)
        } else {
            content.defaultScrollAnchor(.bottom)
        }
    }
}
