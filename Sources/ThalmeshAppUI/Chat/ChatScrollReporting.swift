import SwiftUI

/// Picks the scroll reporting the system supports.
struct ChatScrollReporting: ViewModifier {
    let bottomInset: Double
    let appMoves: Int
    let events: ChatScrollEvents

    @ViewBuilder
    func body(content: Content) -> some View {
        if #available(iOS 18.0, macOS 15.0, *) {
            content.modifier(ModernScrollReporting(events: events))
        } else {
            content.modifier(LegacyScrollReporting(bottomInset: bottomInset, appMoves: appMoves, events: events))
        }
    }
}
