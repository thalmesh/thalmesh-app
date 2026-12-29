import Foundation
import Testing
@testable import ThalmeshAppCore

/// Sending: sent on the host's write reply, one id across tries, the served copy takes the bubble's place.
@MainActor @Suite struct ChatFeedSendTests {
    func feed() -> ChatFeed {
        ChatFeed(chat: Lines.chat, cache: MemoryLineCache())
    }

    @Test func sentOnTheWriteReplyWithoutWaitingForTheServedCopy() async {
        let host = ScriptedHost()
        let feed = feed()
        let id = await feed.send("hello", using: host)
        #expect(feed.lines.first { $0.id == id }?.delivery == .sent)
    }

    @Test func theServedCopyTakesTheBubblesPlace() async throws {
        let host = ScriptedHost()
        let feed = feed()
        let id = try #require(await feed.send("hello", using: host))
        feed.receive(ChatLine(id: id, chat: Lines.chat, author: .me, text: "hello", at: Date()))
        #expect(feed.lines.filter { $0.id == id }.count == 1)
        #expect(feed.lines.first?.delivery == .served)
    }

    @Test func aServedCopyBeforeTheReplyIsNotUndone() {
        let feed = feed()
        let line = ChatLine(id: LineID("x"), chat: Lines.chat, author: .me, text: "hi", at: Date())
        feed.receive(line)
        feed.merge(ChatLine(id: LineID("x"), chat: Lines.chat, author: .me, text: "hi", at: Date(), delivery: .sent))
        #expect(feed.lines.first?.delivery == .served)
    }

    @Test func aRetryKeepsTheLineId() async throws {
        let host = ScriptedHost()
        await host.setSendOutcomes([.noAnswer, nil])
        let feed = feed()
        let id = try #require(await feed.send("deploy", using: host))
        #expect(feed.lines.first?.delivery == .unsure)
        await feed.retry(id, using: host)
        let sends = await host.sends
        #expect(sends.count == 2)
        #expect(Set(sends.map(\.id)) == [id])
        #expect(feed.lines.first?.delivery == .sent)
        #expect(feed.lines.count == 1)
    }

    @Test func refusedAndOfflineFailWithAReason() async {
        let host = ScriptedHost()
        await host.setSendOutcomes([.refused("This chat has ended."), .offline])
        let feed = feed()
        await feed.send("one", using: host)
        await feed.send("two", using: host)
        guard case .failed(let first) = feed.lines[0].delivery, case .failed(let second) = feed.lines[1].delivery else {
            Issue.record("both should have failed")
            return
        }
        #expect(first == "This chat has ended.")
        #expect(second.contains("Not connected"))
    }

    @Test func discardRemovesOnlyAFailedLine() async throws {
        let host = ScriptedHost()
        await host.setSendOutcomes([.offline])
        let feed = feed()
        let failed = try #require(await feed.send("one", using: host))
        let sent = try #require(await feed.send("two", using: host))
        feed.discard(sent)
        feed.discard(failed)
        #expect(feed.lines.map(\.id) == [sent])
    }

    @Test func blankTextIsNotSent() async {
        let host = ScriptedHost()
        let feed = feed()
        #expect(await feed.send("  \n", using: host) == nil)
        #expect(await host.sends.isEmpty)
    }

    @Test func unsentLinesAreNotKept() async {
        let cache = MemoryLineCache()
        let host = ScriptedHost()
        let feed = ChatFeed(chat: Lines.chat, cache: cache)
        await feed.send("hello", using: host)
        feed.receive(Lines.served(1, minute: 1))
        #expect(cache.load(Lines.chat).map(\.id.rawValue) == ["l1"])
    }

    @Test func aServedCopyDuringTheSendStaysServed() async throws {
        let host = ScriptedHost()
        await host.hold()
        let feed = feed()
        let sending = Task { await feed.send("hello", using: host) }
        await waitUntil { await host.waitingCalls == 1 }
        let id = try #require(await host.sends.first?.id)
        #expect(feed.lines.first?.delivery == .sending)
        feed.receive(ChatLine(id: id, chat: Lines.chat, author: .me, text: "hello", at: Date()))
        await host.release()
        _ = await sending.value
        #expect(feed.lines.count == 1)
        #expect(feed.lines.first?.delivery == .served)
        await feed.retry(id, using: host)
        #expect(await host.sends.count == 1)
    }

    @Test func twoSendsAtOnceKeepTheirOrderAndIds() async {
        let host = ScriptedHost()
        let feed = feed()
        async let one = feed.send("one", using: host)
        async let two = feed.send("two", using: host)
        let ids = await [one, two]
        #expect(Set(ids.compactMap { $0 }).count == 2)
        #expect(feed.lines.allSatisfy { $0.delivery == .sent })
    }
}
