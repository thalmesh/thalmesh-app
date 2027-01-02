import Foundation
import os
import ThalmeshAppCore
import ThalmeshMessaging

/// The host link of one paired scope over the mesh: the nodes' state snapshots become the chats (one per tab),
/// their questions become question or permission cards, their direct messages become lines, and the user's
/// lines go out as `tab.say` to the tab's node.
///
/// Answering questions and deciding permissions is not in the mesh's catalogue yet: both return a notice and
/// send nothing. No kind serves older lines, so `lines` pages through what the link has seen (see
/// `MeshHistory.cap`); the app's line cache keeps the rest. `saved()` hands out what the link knows, and a new
/// link started from it shows the same chats, cards and lines before the next snapshot comes.
public actor MeshHostLink: HostLink {
    /// What answer and decide say while the catalogue has no kind for them.
    public static let answerNotice = "Answering from the app is not available for this host yet."
    static let log = Logger(subsystem: "thalmesh-app", category: "mesh-link")

    public nonisolated let id: HostID
    let session: any MeshSession
    var state: HostState = .connecting
    var known: MeshLinkState
    /// The ids of lines the outbox took; sending one again changes nothing.
    var accepted: Set<LineID>
    /// Told what the link knows after each change to its chats, cards or lines.
    var changed: (@Sendable (MeshLinkState) throws -> Void)?
    private var listeners: [UUID: AsyncStream<HostEvent>.Continuation] = [:]
    private var pumps: [Task<Void, Never>] = []
    private var started = false
    private var stopped = false

    /// A link for `scope` over `session`, knowing what `restoring` holds; it listens from the first `events()`
    /// on. The host id is the scope id. Why a permission card cannot be decided is this link's to say, so the
    /// restored cards get the current reason.
    public init(session: any MeshSession, scope: PairedScope, restoring: MeshLinkState = MeshLinkState()) {
        self.id = HostID(scope.scope)
        self.session = session
        self.known = restoring
        self.known.cards.setUnavailable(Self.answerNotice)
        self.known.history.endSending()
        self.accepted = restoring.history.ownIDs
    }

    /// Calls `observer` with what the link knows after each message or sent line that changed its chats, cards
    /// or lines, in order, on the link's actor (so it should be quick, like writing a file).
    public func observeChanges(_ observer: @escaping @Sendable (MeshLinkState) throws -> Void) {
        changed = observer
    }

    deinit {
        pumps.forEach { $0.cancel() }
    }

    /// What the link knows now, to save and to start a later link from.
    public func saved() -> MeshLinkState {
        known
    }

    public func events() -> AsyncStream<HostEvent> {
        let (stream, continuation) = AsyncStream.makeStream(of: HostEvent.self)
        guard !stopped else {
            continuation.finish()
            return stream
        }
        let key = UUID()
        attach(key, continuation)
        continuation.onTermination = { [weak self] _ in
            Task { await self?.detach(key) }
        }
        startPumps()
        return stream
    }

    /// Stops listening to the session for good and ends every event stream; later streams end at once.
    public func stop() {
        stopped = true
        pumps.forEach { $0.cancel() }
        pumps = []
        listeners.values.forEach { $0.finish() }
        listeners = [:]
    }

    public func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage {
        known.history.page(chat, before: before, limit: limit)
    }

    /// Keeps the line before the outbox gets it: if the app is killed in between, the message may still go out,
    /// and the chat must show it.
    public func send(_ line: OutgoingLine) async throws {
        guard !accepted.contains(line.id) else {
            return
        }
        guard let address = MeshMapping.address(of: line.chat), chats.contains(where: { $0.id == line.chat }) else {
            throw SendError.refused("This chat has ended.")
        }
        let body = try MeshMapping.tabSay(line, node: address.node, tab: address.tab)
        let earlier = known.history.line(line.id, in: line.chat)
        recordOwn(line, .sending)
        switch await session.send(body, to: address.node, idempotencyKey: line.id.rawValue) {
        case .accepted:
            accepted.insert(line.id)
            recordOwn(line, .sent)
        case .refused where accepted.contains(line.id):
            return // another try of the same line got through meanwhile
        case .refused(let reason):
            if var earlier {
                // An earlier try that was cut off may have arrived, so its line stays, and in its place.
                earlier.delivery = .unsure
                record(earlier)
            } else {
                known.history.remove(line.id, in: line.chat)
            }
            save()
            throw SendError.refused(reason)
        }
    }

    private func recordOwn(_ line: OutgoingLine, _ delivery: Delivery) {
        record(ChatLine(id: line.id, chat: line.chat, author: .me, text: line.text, at: line.writtenAt, delivery: delivery))
        save()
    }

    public func answer(_ answer: QuestionAnswer) async throws {
        throw SendError.unavailable(Self.answerNotice)
    }

    public func decide(_ decision: PermissionDecision) async throws {
        throw SendError.unavailable(Self.answerNotice)
    }

    /// Every node's chats, nodes in name order, with what each waits for.
    var chats: [ChatSummary] {
        known.chatsByNode.keys.sorted().flatMap { known.chatsByNode[$0] ?? [] }.map { chat in
            var chat = chat
            chat.waiting = known.cards.waiting(in: chat.id)
            return chat
        }
    }

    /// Tells the observer what the link knows; false when it could not keep it.
    @discardableResult
    func save() -> Bool {
        do {
            try changed?(known)
            return true
        } catch {
            ScopeRuntime.log.error("link state not saved: \(String(describing: error), privacy: .private)")
            return false
        }
    }

    func emit(_ event: HostEvent) {
        for continuation in listeners.values {
            continuation.yield(event)
        }
    }

    /// Keeps a line for `lines`; returns whether it was kept (a node's line never replaces the user's).
    @discardableResult
    func record(_ line: ChatLine) -> Bool {
        known.history.record(line)
    }

    private func attach(_ key: UUID, _ continuation: AsyncStream<HostEvent>.Continuation) {
        listeners[key] = continuation
        continuation.yield(.state(state))
        continuation.yield(.chats(chats))
        for question in known.cards.openQuestions {
            continuation.yield(.questionOpened(question))
        }
        for request in known.cards.openPermissions {
            continuation.yield(.permissionOpened(request))
        }
    }

    private func detach(_ key: UUID) {
        listeners[key] = nil
    }

    /// Starts listening once: the session's streams are taken a single time.
    private func startPumps() {
        guard !started else {
            return
        }
        started = true
        let session = session
        pumps = [
            Task { [weak self] in
                for await arrived in await session.inbound() {
                    arrived.settle(await self?.receive(arrived.body) ?? false)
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
