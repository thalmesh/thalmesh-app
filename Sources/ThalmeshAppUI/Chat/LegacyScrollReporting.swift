import SwiftUI

/// Scroll reporting for iOS 17 and macOS 14, which have no scroll phase or geometry callbacks. The list
/// reports where its end marker is and how tall its content is; a `LegacyScrollJudge` decides what changed
/// the reading, the user or the app.
struct LegacyScrollReporting: ViewModifier {
    /// The height the composer and card cover at the bottom.
    let bottomInset: Double
    /// Changes each time the app moves the list.
    let appMoves: Int
    let events: ChatScrollEvents

    @State private var viewport: CGFloat = 0
    @State private var measure = EndMarkerKey.Value()
    @State private var judge = LegacyScrollJudge()
    @State private var atEnd = true

    func body(content: Content) -> some View {
        content
            .measuredHeight($viewport)
            .onPreferenceChange(EndMarkerKey.self) { measure = $0 }
            .onChange(of: reading) { _, new in report(new) }
            .onChange(of: appMoves) { judge.appMoved() }
    }

    private var reading: LegacyScrollReading {
        LegacyScrollReading(
            endMaxY: measure.endMaxY,
            contentHeight: measure.contentHeight,
            viewport: Double(viewport),
            bottomInset: bottomInset)
    }

    private func report(_ reading: LegacyScrollReading) {
        let verdict = judge.judge(reading)
        if verdict.userMoved {
            events.userBegan()
            events.userEnded(verdict.atEnd)
        }
        if atEnd != verdict.atEnd {
            atEnd = verdict.atEnd
        }
        events.position(verdict.atEnd)
        if verdict.resized {
            events.resized()
        }
    }
}
