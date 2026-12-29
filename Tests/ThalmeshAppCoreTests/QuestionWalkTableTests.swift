import Foundation
import Testing
@testable import ThalmeshAppCore

@Suite struct QuestionWalkTableTests {
    private func question(items: Int = 2) -> Question {
        Question(
            id: "q", chat: Lines.chat, asker: "A",
            items: (1...items).map { n in
                QuestionItem(
                    n: n, text: "Q\(n)?",
                    options: [QuestionOption(n: 1, label: "a"), QuestionOption(n: 2, label: "b")])
            },
            openedAt: Date(timeIntervalSince1970: 0))
    }

    @Test func aStoredWalkComesBack() {
        var table = QuestionWalkTable()
        var walk = table.walk(for: question())
        walk.pick(2)
        walk.next()
        table.store(walk)
        let again = table.walk(for: question())
        #expect(again.step == 1)
        #expect(again.picks[1] == [2])
    }

    @Test func theSameIdWithOtherItemsStartsOver() {
        var table = QuestionWalkTable()
        var walk = table.walk(for: question())
        walk.pick(1)
        table.store(walk)
        let fresh = table.walk(for: question(items: 3))
        #expect(fresh.step == 0)
        #expect(fresh.picks.isEmpty)
    }

    @Test func settledQuestionsAreForgotten() {
        var table = QuestionWalkTable()
        var walk = table.walk(for: question())
        walk.pick(1)
        table.store(walk)
        table.keep([])
        #expect(table.walk(for: question()).picks.isEmpty)
    }
}
