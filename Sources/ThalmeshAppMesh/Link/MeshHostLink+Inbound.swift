import Foundation
import ThalmeshAppCore
import ThalmeshMessaging

/// What arrives from the mesh. A message that does not parse, of a kind the app does not show, or marked as
/// test traffic is dropped; only its kind is logged, never its content.
extension MeshHostLink {
    /// Takes one body in; false when what it changed could not be saved.
    func receive(_ body: TMBody) -> Bool {
        guard !body.test else {
            Self.log.debug("ignored test traffic of kind \(body.kind, privacy: .public)")
            return true
        }
        if known.applied?.contains(body.envelopeID) == true {
            return save() // handed over again: its change is in the state already
        }
        let before = known
        apply(body)
        guard known != before else {
            return true
        }
        known.remember(body.envelopeID)
        return save()
    }

    private func apply(_ body: TMBody) {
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
    /// The node's open cards on chats not in the list are settled, and the lines of chats that went away dropped.
    private func apply(_ snapshot: TMAppStateSnapshot, from node: String) {
        guard !node.isEmpty, !snapshot.heartbeat, !(snapshot.tabs.isEmpty && snapshot.hasTabCount) else {
            return
        }
        let rows = snapshot.tabs.filter { !$0.id.isEmpty }.map { MeshMapping.summary($0, host: id, node: node) }
        let kept = Set(rows.map(\.id))
        let gone = (known.chatsByNode[node] ?? []).map(\.id).filter { !kept.contains($0) }
        known.chatsByNode[node] = rows.isEmpty ? nil : rows
        gone.forEach { known.history.drop($0) }
        let unlisted = known.cards.chats.filter { MeshMapping.address(of: $0)?.node == node && !kept.contains($0) }
        for chat in unlisted {
            for cardID in known.cards.ids(in: chat) where known.cards.settle(cardID, in: chat) {
                emit(.settled(id: cardID, chat: chat))
            }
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
            known.cards.open(request)
            emit(.permissionOpened(request))
        } else {
            let open = MeshMapping.question(opened, chat: chat)
            known.cards.open(open)
            emit(.questionOpened(open.question))
        }
        emit(.chats(chats))
    }

    /// Settles the card of the sending node's tab; another node's card of the same id stays.
    private func settle(_ settled: TMAppQuestionSettled, from node: String) {
        guard !node.isEmpty, !settled.tab.isEmpty else {
            return
        }
        let chat = MeshMapping.chat(host: id, node: node, tab: settled.tab)
        guard known.cards.settle(settled.toolUseID, in: chat) else {
            return
        }
        emit(.settled(id: settled.toolUseID, chat: chat))
        emit(.chats(chats))
    }

    /// A direct message from a tab becomes a line in that tab's chat.
    private func deliver(_ dm: TMAppDmSend, body: TMBody) {
        guard !body.node.isEmpty, !body.from.tab.isEmpty else {
            Self.log.debug("ignored a direct message without a sending tab")
            return
        }
        let chat = MeshMapping.chat(host: id, node: body.node, tab: body.from.tab)
        let line = MeshMapping.line(dm, body: body, chat: chat)
        if record(line) {
            emit(.line(line))
        }
    }
}
