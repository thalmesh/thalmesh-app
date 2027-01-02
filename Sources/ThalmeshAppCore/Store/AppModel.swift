import Foundation
import Observation

/// Everything the screens show, over all connected hosts: their state, the merged chats list, the open
/// questions and permission requests, and one `ChatFeed` per chat.
@MainActor @Observable
public final class AppModel {
    public private(set) var hosts: [HostID: HostSummary] = [:]
    public private(set) var sections = ChatSections([])
    public private(set) var questions: [ChatID: [Question]] = [:]
    public private(set) var permissions: [ChatID: [PermissionRequest]] = [:]
    /// A plain sentence per host that needs one: why it cannot connect, or what was lost. Set by whoever runs
    /// the host's link, shown next to the host in the hosts lists.
    public private(set) var hostNotices: [HostID: String] = [:]

    private var links: [HostID: HostLink] = [:]
    private var chatsByHost: [HostID: [ChatSummary]] = [:]
    /// Not observed: asking for a feed from a view's body must not make that view depend on the table.
    @ObservationIgnored private var feeds: [ChatID: ChatFeed] = [:]
    private var listeners: [HostID: Task<Void, Never>] = [:]
    private let cache: LineCache
    private let now: @Sendable () -> Date

    /// How many chats with unread lines are read ahead after a list update.
    public static let readAheadLimit = 3

    public init(cache: LineCache, now: @escaping @Sendable () -> Date = { Date() }) {
        self.cache = cache
        self.now = now
    }

    /// Starts listening to a host. A host already connected is replaced.
    public func connect(_ link: HostLink, summary: HostSummary) {
        disconnect(link.id)
        links[link.id] = link
        hosts[link.id] = summary
        listeners[link.id] = Task { [weak self] in
            let stream = await link.events()
            for await event in stream {
                // A stream of a link that was disconnected or replaced may still yield; drop that.
                guard !Task.isCancelled else {
                    break
                }
                self?.apply(event, from: link.id)
            }
        }
    }

    /// Stops listening to a host and drops its chats from the list.
    public func disconnect(_ host: HostID) {
        listeners.removeValue(forKey: host)?.cancel()
        links[host] = nil
        hosts[host] = nil
        chatsByHost[host] = nil
        questions = questions.filter { $0.key.host != host }
        permissions = permissions.filter { $0.key.host != host }
        rebuildSections()
    }

    /// Disconnects a host that was removed and forgets what was kept of its chats, so that pairing it again
    /// starts from nothing.
    public func remove(_ host: HostID) {
        disconnect(host)
        hostNotices[host] = nil
        for (chat, feed) in feeds where chat.host == host {
            feed.erase()
            feeds[chat] = nil
        }
    }

    /// Sets the sentence shown with a host, or clears it with nil.
    public func setNotice(_ text: String?, for host: HostID) {
        hostNotices[host] = text
    }

    public func link(for chat: ChatID) -> HostLink? {
        links[chat.host]
    }

    /// The feed of a chat; the same object for the app's whole run.
    public func feed(_ chat: ChatID) -> ChatFeed {
        if let feed = feeds[chat] {
            return feed
        }
        let feed = ChatFeed(chat: chat, cache: cache, now: now)
        feeds[chat] = feed
        return feed
    }

    public func summary(_ chat: ChatID) -> ChatSummary? {
        chatsByHost[chat.host]?.first { $0.id == chat }
    }

    /// What the chats list shows next to the hosts pill: how many hosts are online.
    public var onlineHosts: Int {
        hosts.values.filter { $0.state.isOnline }.count
    }

    func apply(_ event: HostEvent, from host: HostID) {
        switch event {
        case .state(let state):
            let wasOnline = hosts[host]?.state.isOnline ?? false
            hosts[host]?.state = state
            if state.isOnline && !wasOnline {
                rereadAfterReconnect(host)
            }
        case .chats(let chats):
            let own = chats.filter { $0.id.host == host }
            chatsByHost[host] = own
            rebuildSections()
            readAhead(own)
        case .line(let line):
            guard line.chat.host == host else {
                return
            }
            feed(line.chat).receive(line)
        case .questionOpened(let question):
            open(question, in: &questions)
        case .permissionOpened(let request):
            open(request, in: &permissions)
        case .settled(let id, let chat):
            questions[chat]?.removeAll { $0.id == id }
            permissions[chat]?.removeAll { $0.id == id }
        }
    }

    private func open<Item: Identifiable>(_ item: Item, in table: inout [ChatID: [Item]])
    where Item.ID == String, Item: ChatScoped {
        guard links[item.chat.host] != nil else {
            return
        }
        var list = table[item.chat] ?? []
        list.removeAll { $0.id == item.id }
        list.append(item)
        table[item.chat] = list
    }

    private func rebuildSections() {
        sections = ChatSections(chatsByHost.values.flatMap { $0 })
    }

    /// After the link was down, every feed of the host may have missed lines: each is read again, so live
    /// lines that come later never join kept lines across a gap.
    private func rereadAfterReconnect(_ host: HostID) {
        guard let link = links[host] else {
            return
        }
        for feed in feeds.values where feed.chat.host == host {
            feed.markStale()
            Task { await feed.readNewest(using: link) }
        }
    }

    /// Reads the newest page of the first few chats with unread lines, so opening one shows it settled. A chat
    /// read within `ChatFeed.freshFor` is not read again.
    private func readAhead(_ chats: [ChatSummary]) {
        let due = chats.filter { $0.unread > 0 }.prefix(Self.readAheadLimit)
        for chat in due {
            guard let link = links[chat.id.host] else {
                continue
            }
            let feed = feed(chat.id)
            Task { await feed.readNewestIfStale(using: link) }
        }
    }
}
