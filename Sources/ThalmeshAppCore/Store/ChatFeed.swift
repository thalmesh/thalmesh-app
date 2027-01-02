import Foundation
import Observation

/// The lines of one chat as the app shows them: the kept tail at once, then the host's newest page, then
/// whatever the host sends while the app runs, with the user's own lines in between as they go out.
///
/// The feed lives as long as the app model, not as long as the screen, so line events that come while the chat
/// is closed are already in it when it opens, and a read ahead done from the chats list settles the opening.
/// It loads the kept lines when it is made, so nothing that arrives later can push them out.
@MainActor @Observable
public final class ChatFeed {
    public let chat: ChatID
    /// Oldest first.
    public private(set) var lines: [ChatLine]
    /// The host has lines older than the first one shown.
    public private(set) var hasOlder = false
    /// The last read failed; the kept lines stay on screen.
    public private(set) var readError: String?

    /// How many lines one read asks for.
    public static let pageSize = 30
    /// A read this recent settles an opening: no second read of the same page.
    public static let freshFor: TimeInterval = 5

    private let cache: LineCache
    private let now: @Sendable () -> Date
    private var lastRead: Date?
    private var readingNewest: Task<Void, Never>?
    private var readingOlder = false
    private var outgoing: [LineID: OutgoingLine] = [:]
    /// Lines the user took off the screen. The host link may still hand them out; only a served copy, which says
    /// that the host has the line, brings one back.
    private var discarded: Set<LineID> = []
    private var erased = false

    public init(chat: ChatID, cache: LineCache, now: @escaping @Sendable () -> Date = { Date() }) {
        self.chat = chat
        self.cache = cache
        self.now = now
        lines = cache.load(chat)
    }

    /// The chat appears: one read of the newest page unless a read just ran. A read under way is joined.
    public func appear(using link: HostLink) async {
        await readNewestIfStale(using: link)
    }

    /// Reads the newest page unless one was read within `freshFor`.
    public func readNewestIfStale(using link: HostLink) async {
        if let lastRead, now().timeIntervalSince(lastRead) < Self.freshFor {
            return
        }
        await readNewest(using: link)
    }

    /// Reads the newest page and merges it. A read under way is joined, not repeated.
    public func readNewest(using link: HostLink) async {
        if let running = readingNewest {
            await running.value
            return
        }
        let task = Task { await self.fetchNewest(using: link) }
        readingNewest = task
        await task.value
        readingNewest = nil
    }

    /// Reads the page before the first served line shown.
    public func readOlder(using link: HostLink) async {
        guard hasOlder, !readingOlder, let first = lines.first(where: { $0.delivery == .served }) else {
            return
        }
        readingOlder = true
        defer { readingOlder = false }
        do {
            let page = try await link.lines(in: chat, before: first.id, limit: Self.pageSize)
            // A newest read may have moved the chat on meanwhile; then the page no longer touches it.
            guard lines.first(where: { $0.delivery == .served })?.id == first.id else {
                return
            }
            readError = nil
            hasOlder = page.hasOlder
            for line in page.lines {
                merge(line)
            }
            keep()
        } catch {
            readError = "Could not load earlier messages."
        }
    }

    /// The link was down: lines may have been missed, so the next read is not skipped as fresh.
    public func markStale() {
        lastRead = nil
    }

    /// A line event from the host.
    public func receive(_ line: ChatLine) {
        guard line.chat == chat else {
            return
        }
        merge(line)
        keep()
    }

    private func fetchNewest(using link: HostLink) async {
        do {
            let page = try await link.lines(in: chat, before: nil, limit: Self.pageSize)
            lastRead = now()
            readError = nil
            mergeNewest(page)
        } catch {
            readError = "Could not load new messages. Showing what this device kept."
        }
    }

    /// Served lines older than the page stay only when the page's oldest line was already shown: otherwise the
    /// host may have lines between them and the page, and the chat would show a hole. Lines newer than the
    /// page (they came while it was read) and the user's own unserved lines always stay.
    private func mergeNewest(_ page: LinePage) {
        if let oldest = page.lines.first {
            let joins = lines.contains { $0.id == oldest.id && $0.delivery == .served }
            if !joins {
                lines.removeAll { $0.delivery == .served && $0.at < oldest.at }
            }
        } else if !page.hasOlder {
            lines.removeAll { $0.delivery == .served }
        }
        hasOlder = page.hasOlder
        for line in page.lines {
            merge(line)
        }
        keep()
    }

    func merge(_ line: ChatLine) {
        if line.delivery == .served {
            outgoing[line.id] = nil
            discarded.remove(line.id)
        } else if discarded.contains(line.id) {
            return
        }
        if let index = lines.firstIndex(where: { $0.id == line.id }) {
            let kept = Self.newer(lines[index], line)
            if kept.at == lines[index].at {
                lines[index] = kept
                return
            }
            lines.remove(at: index)
            insert(kept)
            return
        }
        insert(line)
    }

    private func insert(_ line: ChatLine) {
        let index = lines.lastIndex { $0.at <= line.at }.map { $0 + 1 } ?? 0
        lines.insert(line, at: index)
    }

    /// The host was removed: drops the lines here and in the cache, and keeps nothing a read still under way
    /// brings.
    func erase() {
        erased = true
        lines = []
        cache.save([], for: chat)
    }

    private func keep() {
        guard !erased else {
            return
        }
        cache.save(lines.filter { $0.delivery == .served }, for: chat)
    }

    /// Of two copies of a line, the one further along: a served copy is never replaced by a local state.
    static func newer(_ shown: ChatLine, _ incoming: ChatLine) -> ChatLine {
        if shown.delivery == .served && incoming.delivery != .served {
            return shown
        }
        if shown.delivery == .sent && incoming.delivery == .sending {
            return shown
        }
        return incoming
    }
}

// Sending lives in ChatFeed+Send.swift; it needs the private outgoing table.
extension ChatFeed {
    func clock() -> Date {
        now()
    }

    func remember(_ line: OutgoingLine) {
        outgoing[line.id] = line
    }

    func outgoingLine(_ id: LineID) -> OutgoingLine? {
        outgoing[id]
    }

    func forget(_ id: LineID) {
        outgoing[id] = nil
        discarded.insert(id)
        lines.removeAll { $0.id == id && $0.delivery != .served }
    }
}
