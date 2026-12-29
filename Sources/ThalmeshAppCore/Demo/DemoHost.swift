import Foundation

/// A host that lives in the app, with invented chats: for previews, UI tests and trying the app without a
/// host. It answers every line after `replyDelay` and settles questions and permissions when answered.
public actor DemoHost: HostLink {
    public nonisolated let id: HostID
    private let replyDelay: Duration
    private var chats: [ChatSummary]
    private var lines: [ChatID: [ChatLine]]
    private var open: [String: ChatID] = [:]
    private var question: Question?
    private var permission: PermissionRequest?
    private var listeners: [UUID: AsyncStream<HostEvent>.Continuation] = [:]

    public init(id: HostID = HostID("demo"), now: Date = Date(), replyDelay: Duration = .milliseconds(600)) {
        self.id = id
        self.replyDelay = replyDelay
        chats = DemoContent.chats(host: id, now: now)
        lines = DemoContent.lines(host: id, now: now)
        let question = DemoContent.question(host: id, now: now)
        let permission = DemoContent.permission(host: id, now: now)
        self.question = question
        self.permission = permission
        open = [question.id: question.chat, permission.id: permission.chat]
    }

    public func events() -> AsyncStream<HostEvent> {
        let (stream, continuation) = AsyncStream.makeStream(of: HostEvent.self)
        let key = UUID()
        attach(key, continuation)
        // Runs after attach: the stream exists only now.
        continuation.onTermination = { [weak self] _ in
            Task { await self?.detach(key) }
        }
        return stream
    }

    /// Ends every event stream.
    public func stop() {
        for continuation in listeners.values {
            continuation.finish()
        }
        listeners = [:]
    }

    public func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage {
        let all = lines[chat] ?? []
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
        guard chats.contains(where: { $0.id == line.chat }) else {
            throw SendError.refused("This chat has ended.")
        }
        if lines[line.chat]?.contains(where: { $0.id == line.id }) == true {
            return
        }
        let served = ChatLine(id: line.id, chat: line.chat, author: .me, text: line.text, at: line.writtenAt)
        upsert(served)
        Task { await self.reply(to: line) }
    }

    public func answer(_ answer: QuestionAnswer) async throws {
        try settle(answer.question, in: answer.chat)
    }

    public func decide(_ decision: PermissionDecision) async throws {
        try settle(decision.request, in: decision.chat)
    }

    private func attach(_ key: UUID, _ continuation: AsyncStream<HostEvent>.Continuation) {
        listeners[key] = continuation
        continuation.yield(.state(.online(roundTripMs: 40)))
        continuation.yield(.chats(chats))
        if let question {
            continuation.yield(.questionOpened(question))
        }
        if let permission {
            continuation.yield(.permissionOpened(permission))
        }
    }

    private func detach(_ key: UUID) {
        listeners[key] = nil
    }

    private func emit(_ event: HostEvent) {
        for continuation in listeners.values {
            continuation.yield(event)
        }
    }

    private func upsert(_ line: ChatLine) {
        var chatLines = lines[line.chat] ?? []
        if let index = chatLines.firstIndex(where: { $0.id == line.id }) {
            chatLines[index] = line
        } else {
            chatLines.append(line)
        }
        lines[line.chat] = chatLines
        if let index = chats.firstIndex(where: { $0.id == line.chat }) {
            chats[index].preview = line.plainText
            chats[index].lastActivity = line.at
        }
        emit(.line(line))
        emit(.chats(chats))
    }

    private func settle(_ id: String, in chat: ChatID) throws {
        guard let owner = open[id] else {
            throw SendError.refused("This was already answered.")
        }
        guard owner == chat else {
            throw SendError.refused("This belongs to another chat.")
        }
        open[id] = nil
        if question?.id == id {
            question = nil
        }
        if permission?.id == id {
            permission = nil
        }
        if let index = chats.firstIndex(where: { $0.id == chat }) {
            chats[index].waiting = nil
            chats[index].status = .working
            chats[index].preview = "Working"
        }
        emit(.settled(id: id, chat: chat))
        emit(.chats(chats))
    }

    private func reply(to line: OutgoingLine) async {
        try? await Task.sleep(for: replyDelay)
        let title = chats.first { $0.id == line.chat }?.title ?? "It"
        let text = line.chat.isAssistant ? "Noted. I will take care of it." : title + " is on it."
        upsert(ChatLine(id: .fresh(), chat: line.chat, author: .them, text: text, at: Date()))
    }
}
