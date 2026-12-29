import Foundation
import ThalmeshAppCore
import ThalmeshMessaging

/// What arrives from the mesh. A message that does not parse, or of a kind the app does not show, is dropped;
/// only its kind is logged, never its content.
extension MeshHostLink {
    func receive(_ body: TMBody) {
        do {
            switch body.kind {
            case TMKinds.stateSnapshot:
                apply(try TMAppStateSnapshot(serializedBytes: body.payload), from: body.node)
            case TMKinds.questionOpened:
                open(try TMAppQuestionOpened(serializedBytes: body.payload), from: body.node)
            case TMKinds.questionSettled:
                settle(try TMAppQuestionSettled(serializedBytes: body.payload), from: body.node)
            case TMKinds.dmSend:
                deliver(try TMAppDmSend(serializedBytes: body.payload), body: body)
            default:
                Self.log.debug("ignored a message of kind \(body.kind, privacy: .public)")
            }
        } catch {
            Self.log.notice("dropped a malformed message of kind \(body.kind, privacy: .public)")
        }
    }

    func update(_ newState: HostState) {
        guard newState != state else {
            return
        }
        state = newState
        emit(.state(newState))
    }

    /// A node's full tab list replaces its chats; a heartbeat, or a list the scope withholds, changes nothing.
    /// The open cards of a chat that went away are settled.
    private func apply(_ snapshot: TMAppStateSnapshot, from node: String) {
        guard !node.isEmpty, !snapshot.heartbeat, !(snapshot.tabs.isEmpty && snapshot.hasTabCount) else {
            return
        }
        let rows = snapshot.tabs.filter { !$0.id.isEmpty }.map { MeshMapping.summary($0, host: id, node: node) }
        let kept = Set(rows.map(\.id))
        let gone = (chatsByNode[node] ?? []).map(\.id).filter { !kept.contains($0) }
        chatsByNode[node] = rows.isEmpty ? nil : rows
        for chat in gone {
            settleAll(in: chat)
        }
        emit(.chats(chats))
    }

    /// A question that may grant becomes a permission card, any other a question card.
    private func open(_ opened: TMAppQuestionOpened, from node: String) {
        guard !node.isEmpty, !opened.tab.isEmpty, !opened.toolUseID.isEmpty else {
            return
        }
        let chat = MeshMapping.chat(host: id, node: node, tab: opened.tab)
        if opened.hasGrant && opened.grant.may {
            let request = MeshMapping.permission(opened, chat: chat)
            permissions[request.id] = request
            emit(.permissionOpened(request))
        } else {
            let question = MeshMapping.question(opened, chat: chat)
            questions[question.id] = question
            emit(.questionOpened(question))
        }
        emit(.chats(chats))
    }

    private func settle(_ settled: TMAppQuestionSettled, from node: String) {
        let id = settled.toolUseID
        guard let chat = questions[id]?.chat ?? permissions[id]?.chat,
              chat == MeshMapping.chat(host: self.id, node: node, tab: settled.tab)
        else {
            return
        }
        questions[id] = nil
        permissions[id] = nil
        emit(.settled(id: id, chat: chat))
        emit(.chats(chats))
    }

    private func settleAll(in chat: ChatID) {
        let ids = questions.values.filter { $0.chat == chat }.map(\.id)
            + permissions.values.filter { $0.chat == chat }.map(\.id)
        for id in ids {
            questions[id] = nil
            permissions[id] = nil
            emit(.settled(id: id, chat: chat))
        }
    }

    /// A direct message from a tab becomes a line in that tab's chat.
    private func deliver(_ dm: TMAppDmSend, body: TMBody) {
        guard !body.node.isEmpty, !body.from.tab.isEmpty else {
            Self.log.debug("ignored a direct message without a sending tab")
            return
        }
        let chat = MeshMapping.chat(host: id, node: body.node, tab: body.from.tab)
        emit(.line(record(MeshMapping.line(dm, body: body, chat: chat))))
    }
}
