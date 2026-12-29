import Foundation
import SwiftProtobuf
import ThalmeshAppCore
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// A mesh link over a fake session, for scope "scope-a", and the messages a host node sends.
struct MeshLinkFixture {
    static let scope = PairedScope(
        scope: "scope-a", rootPublicKey: Data(), nodeID: "app-1", mailbox: "mb-app", natsUser: "U", hubs: [])

    let session = FakeMeshSession()
    let link: MeshHostLink

    init() {
        link = MeshHostLink(session: session, scope: Self.scope)
    }

    var host: HostID { link.id }

    func chat(_ node: String, _ tab: String) -> ChatID {
        ChatID(host: host, session: node + "/" + tab)
    }

    func push(_ kind: String, from node: String, tab: String = "", _ message: some SwiftProtobuf.Message) throws {
        session.push(FakeMeshSession.body(kind, from: node, tab: tab, payload: try message.serializedData()))
    }

    func snapshot(from node: String, _ tabs: [(id: String, name: String, title: String)]) throws {
        try push(TMKinds.stateSnapshot, from: node, TMAppStateSnapshot.with {
            $0.atUnixMs = 1_700_000_000_000
            $0.tabs = tabs.map { tab in
                TMAppSnapshotTab.with {
                    $0.id = tab.id
                    $0.name = tab.name
                    $0.title = tab.title
                    $0.status = "working"
                }
            }
        })
    }

    /// A question with one item, or with its text withheld and `count` items.
    func question(
        from node: String, tab: String, id: String, grant: TMAppGrantPreview? = nil, withheld count: Int32? = nil
    ) throws {
        try push(TMKinds.questionOpened, from: node, TMAppQuestionOpened.with {
            $0.tab = tab
            $0.name = "Juniper"
            $0.toolUseID = id
            $0.atUnixMs = 1_700_000_000_000
            $0.count = count ?? 1
            $0.questions = count != nil ? [] : [TMAppQuestionItem.with {
                $0.n = 1
                $0.question = "Ship it?"
                $0.options = [TMAppQuestionOption.with { $0.n = 1; $0.label = "Yes" }]
            }]
            if let grant {
                $0.grant = grant
            }
        })
    }
}

extension HostEvent {
    var isChats: Bool { if case .chats = self { true } else { false } }
    var isSettled: Bool { if case .settled = self { true } else { false } }
    var isLine: Bool { if case .line = self { true } else { false } }
}

/// The next event that matches, skipping the others; nil when the stream ended.
func next(_ events: inout AsyncStream<HostEvent>.Iterator, where match: (HostEvent) -> Bool) async -> HostEvent? {
    while let event = await events.next() {
        if match(event) {
            return event
        }
    }
    return nil
}

/// The chats list of the next `.chats` event.
func nextChats(_ events: inout AsyncStream<HostEvent>.Iterator) async -> [ChatSummary]? {
    guard case .chats(let chats) = await next(&events, where: { if case .chats = $0 { true } else { false } }) else {
        return nil
    }
    return chats
}
