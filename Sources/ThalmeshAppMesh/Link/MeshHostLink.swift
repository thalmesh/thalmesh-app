import Foundation
import os
import ThalmeshAppCore
import ThalmeshMessaging

/// The host link of one paired scope over the mesh: the nodes' state snapshots become the chats (one per tab),
/// their questions become question or permission cards, their direct messages become lines, and the user's
/// lines go out as `tab.say` to the tab's node.
///
/// Answering questions and deciding permissions is not in the mesh's catalogue yet: both return a notice and
/// send nothing. No kind serves older lines, so `lines` pages through what arrived since the link started;
/// the app's line cache keeps the rest.
public actor MeshHostLink: HostLink {
    /// What answer and decide say while the catalogue has no kind for them.
    public static let answerNotice = "Answering from the app is not available for this host yet."
    /// The lane the app's own messages go on: ordered, so a tab gets the user's lines in the order written.
    static let lane = "app"
    static let log = Logger(subsystem: "thalmesh-app", category: "mesh-link")

    public nonisolated let id: HostID
    let session: any MeshSession
    var state: HostState = .connecting
    /// Each node's chats, in the order of its last snapshot.
    var chatsByNode: [String: [ChatSummary]] = [:]
    var questions: [String: Question] = [:]
    var permissions: [String: PermissionRequest] = [:]
    var history: [ChatID: [ChatLine]] = [:]
    /// The ids of lines the outbox took; sending one again changes nothing.
    var accepted: Set<LineID> = []
    private var listeners: [UUID: AsyncStream<HostEvent>.Continuation] = [:]
    private var pumps: [Task<Void, Never>] = []
    private var started = false

    /// A link for `scope` over `session`; it listens from the first `events()` on. The host id is the scope id.
    public init(session: any MeshSession, scope: PairedScope) {
        self.id = HostID(scope.scope)
        self.session = session
    }

    public func events() -> AsyncStream<HostEvent> {
        let (stream, continuation) = AsyncStream.makeStream(of: HostEvent.self)
        let key = UUID()
        attach(key, continuation)
        continuation.onTermination = { [weak self] _ in
            Task { await self?.detach(key) }
        }
        startPumps()
        return stream
    }

    /// Stops listening to the session and ends every event stream.
    public func stop() {
        pumps.forEach { $0.cancel() }
        pumps = []
        listeners.values.forEach { $0.finish() }
        listeners = [:]
    }

    public func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage {
        let all = history[chat] ?? []
        var end = all.count
        if let before {
            guard let index = all.firstIndex(where: { $0.id == before }) else {
                return LinePage(lines: [], hasOlder: false)
            }
            end = index
        }
        let start = max(0, end - max(limit, 1))
        return LinePage(lines: Array(all[start..<end]), hasOlder: start > 0)
    }

    public func send(_ line: OutgoingLine) async throws {
        guard !accepted.contains(line.id) else {
            return
        }
        guard let address = MeshMapping.address(of: line.chat), chats.contains(where: { $0.id == line.chat }) else {
            throw SendError.refused("This chat has ended.")
        }
        let body = try Self.tabSay(line, tab: address.tab)
        switch await session.send(body, to: address.node) {
        case .accepted:
            accepted.insert(line.id)
            record(ChatLine(id: line.id, chat: line.chat, author: .me, text: line.text, at: line.writtenAt, delivery: .sent))
        case .refused(let reason):
            throw SendError.refused(reason)
        }
    }

    public func answer(_ answer: QuestionAnswer) async throws {
        throw SendError.unavailable(Self.answerNotice)
    }

    public func decide(_ decision: PermissionDecision) async throws {
        throw SendError.unavailable(Self.answerNotice)
    }

    /// Every node's chats, nodes in name order, with what each waits for.
    var chats: [ChatSummary] {
        chatsByNode.keys.sorted().flatMap { chatsByNode[$0] ?? [] }.map { chat in
            var chat = chat
            let open = questions.values.filter { $0.chat == chat.id }
            if permissions.values.contains(where: { $0.chat == chat.id }) {
                chat.waiting = .permission
            } else if !open.isEmpty {
                chat.waiting = .question(count: open.reduce(0) { $0 + $1.items.count })
            }
            return chat
        }
    }

    func emit(_ event: HostEvent) {
        for continuation in listeners.values {
            continuation.yield(event)
        }
    }

    /// Keeps a line for `lines` (a known id is replaced) and returns it.
    @discardableResult
    func record(_ line: ChatLine) -> ChatLine {
        var lines = history[line.chat] ?? []
        if let index = lines.firstIndex(where: { $0.id == line.id }) {
            lines[index] = line
        } else {
            lines.append(line)
        }
        history[line.chat] = lines
        return line
    }

    /// The `tab.say` body for a line. Its origin id is the line id, the same on every try.
    static func tabSay(_ line: OutgoingLine, tab: String) throws -> TMBody {
        let say = TMAppTabSay.with {
            $0.tabID = tab
            $0.text = line.text
        }
        let payload = try say.serializedData()
        return TMBody.with {
            $0.kind = TMKinds.tabSay
            $0.lane = lane
            $0.messageClass = .request
            $0.payload = payload
            $0.originID = line.id.rawValue
            $0.originSentAtUnixMs = Int64(line.writtenAt.timeIntervalSince1970 * 1000)
        }
    }

    private func attach(_ key: UUID, _ continuation: AsyncStream<HostEvent>.Continuation) {
        listeners[key] = continuation
        continuation.yield(.state(state))
        continuation.yield(.chats(chats))
        for question in questions.values.sorted(by: { $0.openedAt < $1.openedAt }) {
            continuation.yield(.questionOpened(question))
        }
        for request in permissions.values.sorted(by: { $0.openedAt < $1.openedAt }) {
            continuation.yield(.permissionOpened(request))
        }
    }

    private func detach(_ key: UUID) {
        listeners[key] = nil
    }

    /// Starts listening once: the session's streams are taken a single time, also after `stop()`.
    private func startPumps() {
        guard !started else {
            return
        }
        started = true
        let session = session
        pumps = [
            Task { [weak self] in
                for await body in await session.inbound() {
                    await self?.receive(body)
                }
            },
            Task { [weak self] in
                for await state in await session.states() {
                    await self?.update(MeshMapping.hostState(state))
                }
            },
        ]
    }
}
