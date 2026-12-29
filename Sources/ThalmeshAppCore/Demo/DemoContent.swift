import Foundation

/// The invented chats of the demo host: an assistant and four agents, one asking a question and one asking
/// for a permission. No real names, hosts or data.
enum DemoContent {
    static let assistantName = "Assistant"

    static func chats(host: HostID, now: Date) -> [ChatSummary] {
        [
            ChatSummary(
                id: .assistant(on: host), title: assistantName,
                preview: "Work: the review is queued. Private: dinner is booked.",
                lastActivity: now.addingTimeInterval(-29 * 60), status: .idle),
            ChatSummary(
                id: ChatID(host: host, session: "juniper"), title: "Juniper",
                preview: "Asks: which branch should the fix target?",
                lastActivity: now.addingTimeInterval(-36 * 60), status: .waiting, waiting: .question(count: 2)),
            ChatSummary(
                id: ChatID(host: host, session: "tern"), title: "Tern",
                preview: "Wants to run a script outside its folder",
                lastActivity: now.addingTimeInterval(-54 * 60), status: .waiting, waiting: .permission),
            ChatSummary(
                id: ChatID(host: host, session: "quill"), title: "Quill", preview: "Done: release notes drafted",
                lastActivity: now.addingTimeInterval(-26 * 3600), status: .done),
            ChatSummary(
                id: ChatID(host: host, session: "marlow"), title: "Marlow", preview: "Idle",
                lastActivity: now.addingTimeInterval(-4 * 86400), status: .idle),
        ]
    }

    static func lines(host: HostID, now: Date) -> [ChatID: [ChatLine]] {
        let juniper = ChatID(host: host, session: "juniper")
        let tern = ChatID(host: host, session: "tern")
        let quill = ChatID(host: host, session: "quill")
        let assistant = ChatID.assistant(on: host)
        func line(_ chat: ChatID, _ n: Int, _ author: LineAuthor, _ text: String, minutesAgo: Double) -> ChatLine {
            ChatLine(
                id: LineID(chat.session + "-" + String(n)), chat: chat, author: author, text: text,
                at: now.addingTimeInterval(-minutesAgo * 60))
        }
        let answer = ChatLine(
            id: LineID("assistant-2"), chat: assistant, author: .them,
            parts: [
                LinePart(label: "Work", tone: .attention,
                         text: "Two reviews are queued, and the staging deploy waits for your approval."),
                LinePart(label: "Private", tone: .accent,
                         text: "Dinner at 19:30 is booked. The dentist moved to Thursday."),
            ],
            at: now.addingTimeInterval(-30 * 60))
        return [
            assistant: [
                line(assistant, 1, .me, "What is on for tomorrow?", minutesAgo: 31),
                answer,
                line(assistant, 3, .me, "Approve the deploy after lunch.", minutesAgo: 29),
            ],
            juniper: [
                line(juniper, 1, .me, "Fix the flaky export test.", minutesAgo: 50),
                line(juniper, 2, .them, "Found it: a timezone assumption. I have a fix ready.", minutesAgo: 37),
                line(juniper, 3, .them, "Before I push I need one answer.", minutesAgo: 36),
            ],
            tern: [
                line(tern, 1, .me, "Tidy up the old logs.", minutesAgo: 60),
                line(tern, 2, .them, "The rotate script lives outside my folders, so I need your yes first.",
                     minutesAgo: 54),
            ],
            quill: [
                line(quill, 1, .me, "Draft the release notes.", minutesAgo: 30 * 60),
                line(quill, 2, .them, "Done: release notes drafted.", minutesAgo: 26 * 60),
            ],
        ]
    }

    static func question(host: HostID, now: Date) -> Question {
        Question(
            id: "q-juniper", chat: ChatID(host: host, session: "juniper"), asker: "Juniper",
            items: [
                QuestionItem(n: 1, header: "Branch", text: "Which branch should the fix target?", options: [
                    QuestionOption(n: 1, label: "release/2.4"),
                    QuestionOption(n: 2, label: "main"),
                ]),
                QuestionItem(n: 2, header: "Tests", text: "Run the full suite before pushing?", options: [
                    QuestionOption(n: 1, label: "Yes, the full suite"),
                    QuestionOption(n: 2, label: "Only the export tests"),
                ]),
            ],
            openedAt: now.addingTimeInterval(-36 * 60))
    }

    static func permission(host: HostID, now: Date) -> PermissionRequest {
        PermissionRequest(
            id: "p-tern", chat: ChatID(host: host, session: "tern"), asker: "Tern",
            title: "Tern asks to run a script", what: "./tools/rotate-logs.sh",
            place: "Outside its folders: ~/shared/logs", outside: true,
            choices: [.once, .minutes(60)], openedAt: now.addingTimeInterval(-54 * 60))
    }
}
