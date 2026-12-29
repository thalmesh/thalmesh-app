import SwiftUI

/// Scroll reporting for iOS 18 and macOS 15: the scroll phase says whether the user or the app moves the
/// list, the scroll geometry says where it is.
@available(iOS 18.0, macOS 15.0, *)
struct ModernScrollReporting: ViewModifier {
    let events: ChatScrollEvents
    @State private var atEnd = true

    func body(content: Content) -> some View {
        content
            .onScrollGeometryChange(for: ScrollSnapshot.self) { geometry in
                // The visible rect includes the area under the bottom bar and the keyboard; the end is
                // where the content meets the top of that area.
                let visibleBottom = geometry.contentOffset.y + geometry.containerSize.height
                    - geometry.contentInsets.bottom
                return ScrollSnapshot(
                    atEnd: visibleBottom >= geometry.contentSize.height - ChatScrollMetrics.endTolerance,
                    viewportHeight: geometry.containerSize.height,
                    contentHeight: geometry.contentSize.height,
                    bottomInset: geometry.contentInsets.bottom)
            } action: { old, new in
                if atEnd != new.atEnd {
                    atEnd = new.atEnd
                }
                events.position(new.atEnd)
                if old.viewportHeight != new.viewportHeight
                    || old.contentHeight != new.contentHeight
                    || old.bottomInset != new.bottomInset {
                    events.resized()
                }
            }
            .onScrollPhaseChange { old, new in
                switch (Self.isUser(old), Self.isUser(new)) {
                case (false, true):
                    events.userBegan()
                case (true, false) where new == .idle:
                    events.userEnded(atEnd)
                default:
                    break
                }
            }
    }

    /// The user has the list in hand: touching it, dragging it or letting it glide.
    private static func isUser(_ phase: ScrollPhase) -> Bool {
        phase == .tracking || phase == .interacting || phase == .decelerating
    }
}
