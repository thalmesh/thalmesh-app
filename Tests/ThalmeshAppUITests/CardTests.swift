import Foundation
import Testing
import ThalmeshAppCore
@testable import ThalmeshAppUI

@Suite struct CardTests {
    private let chat = ChatID(host: HostID("demo"), session: "tern")
    private let now = Date(timeIntervalSince1970: 0)

    private func request(_ id: String) -> PermissionRequest {
        PermissionRequest(
            id: id, chat: chat, asker: "Tern", title: "t", what: "w", place: "p", outside: false,
            choices: [.once], openedAt: now)
    }

    private func question(_ id: String) -> Question {
        Question(
            id: id, chat: chat, asker: "Tern",
            items: [QuestionItem(n: 1, text: "Which?", options: [
                QuestionOption(n: 1, label: "A"),
                QuestionOption(n: 2, label: "B"),
            ])],
            openedAt: now)
    }

    @Test func permissionComesBeforeQuestion() {
        let card = OpenCard.first(permissions: [request("p1")], questions: [question("q1")])
        #expect(card == .permission(request("p1")))
    }

    @Test func firstOfEachKindAndNoneWhenEmpty() {
        #expect(OpenCard.first(permissions: [], questions: [question("q1"), question("q2")]) == .question(question("q1")))
        #expect(OpenCard.first(permissions: [], questions: []) == nil)
    }

    @Test func choicesAreOrderedShortestFirstAndLongestIsPrimary() {
        let choices: [PermissionLength] = [.minutes(60), .once, .minutes(15)]
        #expect(PermissionChoices.ordered(choices) == [.once, .minutes(15), .minutes(60)])
        #expect(PermissionChoices.primary(choices) == .minutes(60))
        #expect(PermissionChoices.primary([]) == nil)
    }

    @Test func shortestChoiceInWords() {
        #expect(PermissionChoices.shortestText([.once, .minutes(60)]) == "Once")
        #expect(PermissionChoices.shortestText([.minutes(60)]) == "1 hour")
        #expect(PermissionChoices.shortestText([.minutes(15)]) == "15 min")
    }

    @Test func reviewWordsPickedOwnAndSkipped() {
        let q = Question(
            id: "q", chat: chat, asker: "Tern",
            items: [
                QuestionItem(n: 1, text: "One?", multiSelect: true, options: [
                    QuestionOption(n: 1, label: "A"), QuestionOption(n: 2, label: "B"),
                ]),
                QuestionItem(n: 2, text: "Two?", options: [QuestionOption(n: 1, label: "X")]),
                QuestionItem(n: 3, text: "Three?", options: [QuestionOption(n: 1, label: "Y")]),
            ],
            openedAt: now)
        var walk = QuestionWalk(q)
        walk.pick(1)
        walk.pick(2)
        walk.next()
        walk.write("my words")
        walk.next()
        walk.skip()
        let texts = q.items.map { AnswerSummary.text(for: $0, in: walk) }
        #expect(texts == ["A, B", "my words", "Skipped"])
    }
}
