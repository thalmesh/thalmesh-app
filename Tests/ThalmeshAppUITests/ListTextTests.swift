import Foundation
import Testing
import ThalmeshAppCore
@testable import ThalmeshAppUI

@Suite struct ListTextTests {
    private let chat = ChatID(host: HostID("demo"), session: "juniper")
    private let now = Date(timeIntervalSince1970: 100_000)

    @Test func hostStatusWords() {
        #expect(HostStatusText.text(for: .online(roundTripMs: 40), now: now) == "Online")
        #expect(HostStatusText.text(for: .connecting, now: now) == "Connecting")
        let since = now.addingTimeInterval(-12 * 60)
        #expect(HostStatusText.text(for: .offline(since: since), now: now) == "Offline: no answer for 12 min")
        #expect(HostStatusText.text(for: .offline(since: now), now: now) == "Offline: no answer for 1 min")
    }

    @Test func rowLabelJoinsTitleReasonAndPreview() {
        let waiting = ChatSummary(id: chat, title: "Juniper", preview: "Which branch?", waiting: .question(count: 2))
        #expect(ChatRow.accessibilityText(for: waiting) == "Juniper, asks a question, Which branch?")
        let permission = ChatSummary(id: chat, title: "Tern", preview: "A script", waiting: .permission)
        #expect(ChatRow.accessibilityText(for: permission) == "Tern, asks for permission, A script")
        let unread = ChatSummary(id: chat, title: "Quill", preview: "Done", unread: 3)
        #expect(ChatRow.accessibilityText(for: unread) == "Quill, Done, 3 unread")
    }

    @Test func onlyNewLinesFromThemCount() {
        func line(_ id: String, _ author: LineAuthor, at: Double) -> ChatLine {
            ChatLine(id: LineID(id), chat: chat, author: author, text: id, at: Date(timeIntervalSince1970: at))
        }
        let old = [line("a", .them, at: 10), line("b", .me, at: 20)]
        let new = [line("older", .them, at: 5)] + old + [line("c", .them, at: 30), line("d", .me, at: 40)]
        #expect(NewLines.fromThem(old: old, new: new) == 1)
        #expect(NewLines.fromThem(old: [], new: old) == 1)
    }
}
