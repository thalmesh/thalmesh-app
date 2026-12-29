import Testing
@testable import ThalmeshAppUI

/// Where a refusal's notice lives and when it goes.
@Suite struct BottomNoticeTests {
    @Test func aRefusalOutlivesTheCardItSettled() {
        let notice = BottomNotice(text: "Answered elsewhere.", card: "p-1")
        #expect(notice.afterCardChange(to: nil) == notice)
        #expect(notice.afterCardChange(to: "p-1") == notice)
    }

    @Test func aNewCardTakesTheNoticeAway() {
        let notice = BottomNotice(text: "Answered elsewhere.", card: "p-1")
        #expect(notice.afterCardChange(to: "q-2") == nil)
    }

    @Test func aComposerNoticeIsTakenAwayByAnyCard() {
        let notice = BottomNotice(text: BottomNotice.notConnected, card: nil)
        #expect(notice.afterCardChange(to: nil) == notice)
        #expect(notice.afterCardChange(to: "q-1") == nil)
    }

    @Test func aPlacePrefixIsSplitFromThePath() {
        let place = PermissionPlace("Outside its folders: ~/shared/logs")
        #expect(place.prefix == "Outside its folders:")
        #expect(place.value == "~/shared/logs")
        let plain = PermissionPlace("~/work")
        #expect(plain.prefix.isEmpty)
        #expect(plain.value == "~/work")
    }

    @Test func aCardThatWasAlreadyWaitingLeavesTheNotice() {
        let notice = BottomNotice(text: "Answered elsewhere.", card: "p-1", known: ["q-2"])
        #expect(notice.afterCardChange(to: "q-2") == notice)
        #expect(notice.afterCardChange(to: "q-3") == nil)
    }
}
