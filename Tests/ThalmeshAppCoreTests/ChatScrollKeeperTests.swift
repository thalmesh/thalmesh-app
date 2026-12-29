import Testing
@testable import ThalmeshAppCore

/// Only the user's own scrolling decides whether the chat follows its end.
@Suite struct ChatScrollKeeperTests {
    @Test func answeringACardAtTheEndKeepsTheEnd() {
        var keeper = ChatScrollKeeper()
        // The card is answered, goes away, the composer comes back, the keyboard goes: each a content change.
        for _ in 0..<4 {
            let moved1 = keeper.contentChanged()
            #expect(moved1)
        }
        #expect(keeper.mode == .following)
    }

    @Test func aGrowingCardKeepsTheEnd() {
        var keeper = ChatScrollKeeper()
        let moved2 = keeper.contentChanged()
        #expect(moved2)
        let moved3 = keeper.landed(atEnd: false)
        #expect(moved3)
        let moved4 = keeper.contentChanged()
        #expect(moved4)
        let moved5 = keeper.landed(atEnd: true)
        #expect(!moved5)
        #expect(keeper.mode == .following)
    }

    @Test func newLinesWhileReadingLeaveTheUserWhereTheyRead() {
        var keeper = ChatScrollKeeper()
        keeper.scrollBegan()
        keeper.scrollEnded(atEnd: false)
        let moved6 = keeper.contentChanged(newFromThem: 2)
        #expect(!moved6)
        let moved7 = keeper.contentChanged()
        #expect(!moved7)
        #expect(keeper.missed == 2)
        #expect(keeper.mode == .reading)
    }

    @Test func contentChangesWhileTheFingerIsDownDoNotMove() {
        var keeper = ChatScrollKeeper()
        keeper.scrollBegan()
        let moved8 = keeper.contentChanged(newFromThem: 1)
        #expect(!moved8)
        keeper.scrollEnded(atEnd: true)
        #expect(keeper.mode == .following)
        #expect(keeper.missed == 0)
    }

    @Test func sendingOrTheButtonBringsTheEndBack() {
        var keeper = ChatScrollKeeper()
        keeper.scrollBegan()
        keeper.scrollEnded(atEnd: false)
        _ = keeper.contentChanged(newFromThem: 3)
        let moved9 = keeper.userSent()
        #expect(moved9)
        #expect(keeper.mode == .following)
        #expect(keeper.missed == 0)
    }

    @Test func shortLandingsStopAfterTheLimit() {
        var keeper = ChatScrollKeeper()
        _ = keeper.contentChanged()
        for _ in 0..<ChatScrollKeeper.maxShortLandings {
            let moved10 = keeper.landed(atEnd: false)
            #expect(moved10)
        }
        let moved11 = keeper.landed(atEnd: false)
        #expect(!moved11)
    }

    @Test func theJumpButtonStaysWhileTheUserDrags() {
        var keeper = ChatScrollKeeper()
        #expect(!keeper.showsJumpButton(atEnd: false))  // following: never
        keeper.scrollBegan()
        keeper.scrollEnded(atEnd: false)
        #expect(keeper.showsJumpButton(atEnd: false))
        keeper.scrollBegan()
        #expect(keeper.mode == .scrolling)
        #expect(keeper.showsJumpButton(atEnd: false))
        keeper.scrollEnded(atEnd: true)
        #expect(!keeper.showsJumpButton(atEnd: true))
    }
}
