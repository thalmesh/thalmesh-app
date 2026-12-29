import Testing
@testable import ThalmeshAppUI

/// On the older systems only a move of the end marker with everything else standing still is the user's.
@Suite struct LegacyScrollJudgeTests {
    private func reading(
        end: Double = 800, content: Double = 1000, viewport: Double = 700, inset: Double = 100
    ) -> LegacyScrollReading {
        LegacyScrollReading(endMaxY: end, contentHeight: content, viewport: viewport, bottomInset: inset)
    }

    private func settled() -> LegacyScrollJudge {
        var judge = LegacyScrollJudge()
        _ = judge.judge(reading())
        return judge
    }

    @Test func theInsetIsNotPartOfTheVisibleArea() {
        // The viewport is 700 but 100 of it is under the composer: the end marker at 800 is 200 short.
        #expect(!reading(end: 800, viewport: 700, inset: 100).atEnd)
        #expect(reading(end: 600, viewport: 700, inset: 100).atEnd)
        #expect(reading(end: 620, viewport: 700, inset: 100).atEnd)
    }

    @Test func aMoveWithEverythingElseStillIsTheUsers() {
        var judge = settled()
        let verdict = judge.judge(reading(end: 400))
        #expect(verdict.userMoved)
        #expect(!verdict.resized)
        #expect(verdict.atEnd)
    }

    @Test func growingContentIsTheAppsNotTheUsers() {
        var judge = settled()
        let verdict = judge.judge(reading(end: 900, content: 1100))
        #expect(verdict.resized)
        #expect(!verdict.userMoved)
    }

    @Test func aKeyboardOrInsetChangeIsTheAppsNotTheUsers() {
        var judge = settled()
        let keyboard = judge.judge(reading(end: 500, viewport: 450))
        #expect(keyboard.resized)
        #expect(!keyboard.userMoved)
        let card = judge.judge(reading(end: 450, viewport: 450, inset: 250))
        #expect(card.resized)
        #expect(!card.userMoved)
    }

    @Test func theFirstReadingIsNothing() {
        var judge = LegacyScrollJudge()
        let verdict = judge.judge(reading())
        #expect(!verdict.resized)
        #expect(!verdict.userMoved)
    }

    @Test func theMoveTheAppAskedForIsNotTheUsers() {
        var judge = settled()
        judge.appMoved()
        #expect(!judge.judge(reading(end: 600)).userMoved)
        #expect(judge.judge(reading(end: 500)).userMoved)
    }

    @Test func aReadingThatDidNotChangeIsNothing() {
        var judge = settled()
        let verdict = judge.judge(reading())
        #expect(!verdict.userMoved)
        #expect(!verdict.resized)
    }

    @Test func anAppMoveThatMovedNothingDoesNotSwallowTheUsersFlick() {
        var judge = settled()
        judge.appMoved()
        // The app's scroll to the end moved nothing; the user's flick lands away from the end.
        let verdict = judge.judge(reading(end: 900))
        #expect(verdict.userMoved)
        #expect(!verdict.atEnd)
    }

    @Test func anAppMoveToTheEndIsTheApps() {
        var judge = settled()
        judge.appMoved()
        let verdict = judge.judge(reading(end: 600))
        #expect(verdict.atEnd)
        #expect(!verdict.userMoved)
    }
}
