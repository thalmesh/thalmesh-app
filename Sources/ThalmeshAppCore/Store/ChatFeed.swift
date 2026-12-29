import Foundation
import Observation

/// The lines of one chat as the app shows them: the kept tail at once, then the host's newest page, then
/// whatever the host sends while the app runs, with the user's own lines in between as they go out.
///
/// The feed lives as long as the app model, not as long as the screen, so line events that come while the chat
/// is closed are already in it when it opens, and a read ahead done from the chats list settles the opening.
@MainActor @Observable
public final class ChatFeed {
    public let chat: ChatID
    /// Oldest first.
    public private(set) var lines: [ChatLine] = []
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
    private var reading = false
    private var outgoing: [LineID: OutgoingLine] = [:]

    public init(chat: ChatID, cache: LineCache, now: @escaping @Sendable () -> Date = { Date() }) {
        self.chat = chat
        self.cache = cache
        self.now = now
    }

    /// Draws the kept lines, in the same pass as the screen that calls it. Does nothing once lines are shown.
    public func showKept() {
        guard lines.isEmpty else {
            return
        }
        lines = cache.load(chat)
    }

    /// The chat appears: the kept lines at once, then one read of the newest page unless a read just ran.
    public func appear(using link: HostLink) async {
        showKept()
        if let lastRead, now().timeIntervalSince(lastRead) < Self.freshFor {
            return
        }
        await readNewest(using: link)
    }

    /// Reads the newest page and merges it. Kept lines older than the page are dropped when the host has
    /// lines between them and the page, so the chat never shows a hole.
    public func readNewest(using link: HostLink) async {
        guard !reading else {
            return
        }
        reading = true
        defer { reading = false }
        do {
            let page = try await link.lines(in: chat, before: nil, limit: Self.pageSize)
            lastRead = now()
            readError = nil
            mergeNewest(page)
        } catch {
            readError = "Could not load new messages. Showing what this device kept."
        }
    }

    /// Reads the page before the first line shown.
    public func readOlder(using link: HostLink) async {
        guard hasOlder, !reading, let first = lines.first else {
            return
        }
        reading = true
        defer { reading = false }
        guard let page = try? await link.lines(in: chat, before: first.id, limit: Self.pageSize) else {
            return
        }
        hasOlder = page.hasOlder
        for line in page.lines {
            merge(line)
        }
    }

    /// A line event from the host.
    public func receive(_ line: ChatLine) {
        guard line.chat == chat else {
            return
        }
        merge(line)
        if line.delivery == .served {
            outgoing[line.id] = nil
        }
        keep()
    }

    /// Kept lines that do not reach the page are dropped: when the page does not overlap them, the host may
    /// have lines between the two (page.hasOlder) or none of them any more (the page is the whole chat).
    /// The user's own unserved lines always stay.
    private func mergeNewest(_ page: LinePage) {
        let kept = Set(lines.filter { $0.delivery == .served }.map(\.id))
        let overlaps = page.lines.contains { kept.contains($0.id) }
        if !kept.isEmpty && !overlaps {
            lines.removeAll { $0.delivery == .served }
        }
        hasOlder = page.hasOlder
        for line in page.lines {
            merge(line)
        }
        keep()
    }

    func merge(_ line: ChatLine) {
        if let index = lines.firstIndex(where: { $0.id == line.id }) {
            lines[index] = Self.newer(lines[index], line)
            return
        }
        let index = lines.lastIndex { $0.at <= line.at }.map { $0 + 1 } ?? 0
        lines.insert(line, at: index)
    }

    private func keep() {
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
        lines.removeAll { $0.id == id && $0.delivery != .served }
    }
}
