import CryptoKit
import Foundation
import ThalmeshAppCore
import ThalmeshMessaging

/// Turns the mesh's application messages into the app's models. A chat is one tab on one node; its session
/// is "<node>/<tab>".
enum MeshMapping {
    /// The chat of a tab on a node.
    static func chat(host: HostID, node: String, tab: String) -> ChatID {
        ChatID(host: host, session: node + "/" + tab)
    }

    /// The node and the tab a chat addresses; nil for the assistant's thread and malformed sessions.
    static func address(of chat: ChatID) -> (node: String, tab: String)? {
        guard let slash = chat.session.firstIndex(of: "/") else {
            return nil
        }
        let node = String(chat.session[..<slash])
        let tab = String(chat.session[chat.session.index(after: slash)...])
        return node.isEmpty || tab.isEmpty ? nil : (node, tab)
    }

    /// A chats list row for a tab: named by the tab's name, with its title as the second line.
    static func summary(_ tab: TMAppSnapshotTab, host: HostID, node: String) -> ChatSummary {
        let title = tab.name.isEmpty ? (tab.title.isEmpty ? tab.id : tab.title) : tab.name
        return ChatSummary(
            id: chat(host: host, node: node, tab: tab.id),
            title: title,
            preview: tab.name.isEmpty ? "" : tab.title,
            lastActivity: date(tab.sinceUnixMs),
            status: AgentStatus(rawValue: tab.status.lowercased()) ?? .unknown)
    }

    /// The question card for an opened question. A question whose text the scope withholds gets one item that
    /// says so, and waits on the host's count of items.
    static func question(_ opened: TMAppQuestionOpened, chat: ChatID) -> OpenQuestion {
        var items = opened.questions.map { item in
            QuestionItem(
                n: Int(item.n),
                header: item.header,
                text: item.question,
                multiSelect: item.multiSelect,
                options: item.options.map { QuestionOption(n: Int($0.n), label: $0.label, detail: $0.description_p) })
        }
        let waiting = items.isEmpty ? max(Int(opened.count), 1) : items.count
        if items.isEmpty {
            items = [QuestionItem(n: 1, text: "The question's text is kept on the host.", options: [])]
        }
        let question = Question(
            id: opened.toolUseID,
            chat: chat,
            asker: opened.name,
            items: items,
            openedAt: date(opened.atUnixMs) ?? Date())
        return OpenQuestion(question: question, waiting: waiting)
    }

    /// The permission card for a question that may grant: what the grants reach and where. The catalogue has
    /// no lengths, so the only choice is once.
    static func permission(_ opened: TMAppQuestionOpened, chat: ChatID) -> PermissionRequest {
        let grants = opened.grant.options.flatMap(\.grants)
        let targets = unique(grants.map { $0.target.isEmpty ? $0.grantScope : $0.target })
        let places = unique(grants.map(\.repo))
        let asker = opened.name.isEmpty ? "An agent" : opened.name
        return PermissionRequest(
            id: opened.toolUseID,
            chat: chat,
            asker: opened.name,
            title: asker + " asks for a permission",
            what: targets.isEmpty ? (opened.questions.first?.question ?? "") : targets.joined(separator: ", "),
            place: places.joined(separator: ", "),
            outside: opened.grant.options.contains { $0.outside || $0.grants.contains(where: \.outside) },
            choices: [.once],
            openedAt: date(opened.atUnixMs) ?? Date(),
            unavailableReason: MeshHostLink.answerNotice)
    }

    /// A direct message as an assistant line. Its id is the message it updates, else the sender's own id,
    /// else the envelope id, so an update replaces the line it updates. ("The DM this one updates" is all the
    /// catalogue says of `of`; it is taken to be that DM's id.) Every id starts with "dm:", so it never names
    /// one of the user's lines.
    static func line(_ dm: TMAppDmSend, body: TMBody, chat: ChatID) -> ChatLine {
        let id: String
        if !dm.of.isEmpty {
            id = dm.of
        } else if !body.originID.isEmpty {
            id = body.originID
        } else {
            id = body.envelopeID.map { String(format: "%02x", $0) }.joined()
        }
        let at = body.originSentAtUnixMs > 0 ? body.originSentAtUnixMs : body.sentAtUnixMs
        return ChatLine(id: LineID("dm:" + id), chat: chat, author: .them, text: dm.text, at: date(at) ?? Date())
    }

    /// The `tab.say` body for a line, on the lane of its chat. Its origin id is the line id, the same on every try.
    static func tabSay(_ line: OutgoingLine, node: String, tab: String) throws -> TMBody {
        let say = TMAppTabSay.with {
            $0.tabID = tab
            $0.text = line.text
        }
        let payload = try say.serializedData()
        return TMBody.with {
            $0.kind = TMKinds.tabSay
            $0.lane = lane(node: node, tab: tab)
            $0.messageClass = .request
            $0.payload = payload
            $0.originID = line.id.rawValue
            $0.originSentAtUnixMs = Int64(line.writtenAt.timeIntervalSince1970 * 1000)
        }
    }

    /// One ordered lane per chat, so a tab gets the user's lines in order and a gap toward one tab never holds
    /// up another. Lane names are short lowercase tokens, so the chat is hashed: "app-" and 28 hex digits.
    static func lane(node: String, tab: String) -> String {
        let digest = SHA256.hash(data: Data((node + "/" + tab).utf8))
        return "app-" + digest.map { String(format: "%02x", $0) }.joined().prefix(28)
    }

    static func hostState(_ state: MeshSessionState) -> HostState {
        switch state {
        case .connecting:
            return .connecting
        case .connected:
            return .online(roundTripMs: nil)
        case .offline(let since):
            return .offline(since: since)
        }
    }

    /// A time from unix milliseconds; nil for 0 (unknown).
    static func date(_ unixMs: Int64) -> Date? {
        unixMs > 0 ? Date(timeIntervalSince1970: Double(unixMs) / 1000) : nil
    }

    private static func unique(_ values: [String]) -> [String] {
        var seen = Set<String>()
        return values.filter { !$0.isEmpty && seen.insert($0).inserted }
    }
}
