import Foundation
import Testing
@testable import ThalmeshAppCore

@Suite struct QuestionWalkTests {
    let question = Question(
        id: "q", chat: Lines.chat, asker: "A",
        items: [
            QuestionItem(n: 1, text: "One?", options: [QuestionOption(n: 1, label: "a"), QuestionOption(n: 2, label: "b")]),
            QuestionItem(n: 2, text: "Two?", multiSelect: true,
                         options: [QuestionOption(n: 1, label: "x"), QuestionOption(n: 2, label: "y")]),
        ],
        openedAt: Date())

    @Test func singleChoiceReplacesMultipleToggles() {
        var walk = QuestionWalk(question)
        walk.pick(1)
        walk.pick(2)
        #expect(walk.picks[1] == [2])
        walk.next()
        walk.pick(2)
        walk.pick(1)
        walk.pick(2)
        #expect(walk.picks[2] == [1])
        #expect(walk.position == "2 of 2")
    }

    @Test func ownTextReplacesPicks() {
        var walk = QuestionWalk(question)
        walk.pick(1)
        walk.write("  neither  ")
        #expect(walk.picks[1] == nil)
        #expect(walk.ownText[1] == "neither")
        walk.pick(2)
        #expect(walk.ownText[1] == nil)
    }

    @Test func turningToOwnWordsClearsThePicks() {
        var walk = QuestionWalk(question)
        walk.pick(1)
        walk.clearPicks()
        #expect(!walk.isPicked(1))
        #expect(!walk.isAnswered)
    }

    @Test func skipClearsAndReviewFollowsTheLastItem() {
        var walk = QuestionWalk(question)
        walk.pick(1)
        walk.skip()
        walk.next()
        #expect(walk.isReviewing)
        #expect(walk.answer?.picks == nil || walk.answer == nil)
        walk.back()
        walk.pick(2)
        walk.next()
        #expect(walk.answer?.picks == [2: [2]])
    }

    @Test func nothingAnsweredSendsNothing() {
        var walk = QuestionWalk(question)
        walk.skip()
        walk.skip()
        #expect(walk.answer == nil)
    }

    @Test func unknownOptionIsIgnored() {
        var walk = QuestionWalk(question)
        walk.pick(9)
        #expect(!walk.isAnswered)
    }
}
