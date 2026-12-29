import Foundation
import Testing
@testable import ThalmeshAppCore

@Suite struct ChatSectionsTests {
    let host = HostID("h")
    let now = Date(timeIntervalSince1970: 1_000_000)

    func chat(_ session: String, minutesAgo: Double?, waiting: WaitReason? = nil) -> ChatSummary {
        ChatSummary(
            id: ChatID(host: host, session: session), title: session.isEmpty ? "Assistant" : session,
            lastActivity: minutesAgo.map { now.addingTimeInterval(-$0 * 60) }, waiting: waiting)
    }

    @Test func assistantFirstThenWaitingThenEarlier() {
        let sections = ChatSections([
            chat("old", minutesAgo: 300),
            chat("asks", minutesAgo: 200, waiting: .question(count: 2)),
            chat("", minutesAgo: 900),
            chat("new", minutesAgo: 1),
            chat("perm", minutesAgo: 5, waiting: .permission),
        ])
        #expect(sections.ordered.map(\.id.session) == ["", "perm", "asks", "new", "old"])
    }

    @Test func chatsWithoutActivityGoLastByTitle() {
        let sections = ChatSections([chat("b", minutesAgo: nil), chat("a", minutesAgo: nil), chat("c", minutesAgo: 9)])
        #expect(sections.earlier.map(\.id.session) == ["c", "a", "b"])
    }

    @Test func assistantsOfSeveralHostsStayOnTop() {
        let other = ChatSummary(id: .assistant(on: HostID("other")), title: "Assistant", lastActivity: now)
        let sections = ChatSections([chat("x", minutesAgo: 0), other, chat("", minutesAgo: 60)])
        #expect(sections.assistant.count == 2)
        #expect(sections.ordered.first?.id.host == HostID("other"))
    }

    @Test func tiesAreOrderedTheSameWhateverTheInput() {
        let a = ChatSummary(id: ChatID(host: host, session: "b"), title: "Tern", lastActivity: now)
        let b = ChatSummary(id: ChatID(host: host, session: "a"), title: "tern", lastActivity: now)
        #expect(ChatSections([a, b]).ordered == ChatSections([b, a]).ordered)
        #expect(ChatSections([a, b]).ordered.first?.id.session == "a")
    }

    @Test func badgeCounts() {
        #expect(WaitReason.question(count: 3).badgeCount == 3)
        #expect(WaitReason.question(count: 0).badgeCount == 1)
        #expect(WaitReason.permission.badgeCount == 1)
    }

    @Test func permissionTitles() {
        #expect(PermissionLength.once.allowTitle == "Allow once")
        #expect(PermissionLength.minutes(60).allowTitle == "Allow 1 hour")
        #expect(PermissionLength.minutes(120).allowTitle == "Allow 2 hours")
        #expect(PermissionLength.minutes(15).allowTitle == "Allow 15 min")
    }
}
