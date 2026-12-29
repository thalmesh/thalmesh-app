import Foundation
import Testing
@testable import ThalmeshAppCore

/// What reaches a feed before and while it is read: kept lines are never pushed out, live lines never lost,
/// and the chat never shows a hole.
@MainActor @Suite struct ChatFeedMergeTests {
    func keptCache(_ numbers: [Int]) -> MemoryLineCache {
        let cache = MemoryLineCache()
        cache.save(numbers.map { Lines.served($0, minute: Double($0)) }, for: Lines.chat)
        return cache
    }

    func ids(_ feed: ChatFeed) -> [String] {
        feed.lines.map(\.id.rawValue)
    }

    @Test func aLineBeforeOpeningJoinsTheKeptLines() {
        let cache = keptCache([1, 2])
        let feed = ChatFeed(chat: Lines.chat, cache: cache)
        feed.receive(Lines.served(3, minute: 3))
        feed.showKept()
        #expect(ids(feed) == ["l1", "l2", "l3"])
        #expect(cache.load(Lines.chat).count == 3)
    }

    @Test func aLiveLineDuringTheReadIsKept() async {
        let host = ScriptedHost()
        await host.setPage(Lines.page([1], hasOlder: false))
        await host.hold()
        let feed = ChatFeed(chat: Lines.chat, cache: MemoryLineCache())
        let read = Task { await feed.readNewest(using: host) }
        await waitUntil { await host.waitingCalls == 1 }
        feed.receive(Lines.served(2, minute: 2))
        await host.release()
        await read.value
        #expect(ids(feed) == ["l1", "l2"])
    }

    @Test func aPageThatDoesNotReachTheKeptLinesLeavesNoHole() async {
        let host = ScriptedHost()
        await host.setPage(Lines.page([70, 71], hasOlder: true))
        let feed = ChatFeed(chat: Lines.chat, cache: keptCache([1, 2]))
        feed.receive(Lines.served(71, minute: 71))
        await feed.readNewest(using: host)
        #expect(ids(feed) == ["l70", "l71"])
        #expect(feed.hasOlder)
    }

    @Test func aReadUnderWayIsJoinedNotRepeated() async {
        let host = ScriptedHost()
        await host.hold()
        let feed = ChatFeed(chat: Lines.chat, cache: MemoryLineCache())
        let first = Task { await feed.readNewest(using: host) }
        await waitUntil { await host.waitingCalls == 1 }
        let second = Task { await feed.appear(using: host) }
        await host.release()
        await first.value
        await second.value
        #expect(await host.reads == 1)
    }

    @Test func olderPagesStartBeforeTheFirstServedLine() async {
        let host = ScriptedHost()
        await host.setPage(Lines.page([5, 6], hasOlder: true))
        await host.setOlderPage(Lines.page([3, 4], hasOlder: false))
        let feed = ChatFeed(chat: Lines.chat, cache: MemoryLineCache())
        await feed.readNewest(using: host)
        await feed.readOlder(using: host)
        #expect(await host.olderBefore == [LineID("l5")])
        #expect(ids(feed) == ["l3", "l4", "l5", "l6"])
        #expect(!feed.hasOlder)
    }

    @Test func aFailedOlderReadSaysSo() async {
        let host = ScriptedHost()
        await host.setPage(Lines.page([5], hasOlder: true))
        let feed = ChatFeed(chat: Lines.chat, cache: MemoryLineCache())
        await feed.readNewest(using: host)
        await host.setFailReads(true)
        await feed.readOlder(using: host)
        #expect(feed.readError != nil)
        #expect(feed.hasOlder)
    }

    @Test func aServedCopyWithTheHostsTimeMovesToItsPlace() {
        let feed = ChatFeed(chat: Lines.chat, cache: MemoryLineCache())
        feed.receive(Lines.served(1, minute: 1))
        feed.receive(Lines.served(2, minute: 2))
        let mine = ChatLine(id: LineID("m"), chat: Lines.chat, author: .me, text: "hi",
                            at: Date(timeIntervalSince1970: 3 * 60), delivery: .sent)
        feed.merge(mine)
        feed.receive(ChatLine(id: LineID("m"), chat: Lines.chat, author: .me, text: "hi",
                              at: Date(timeIntervalSince1970: 90)))
        #expect(ids(feed) == ["l1", "m", "l2"])
    }
}
