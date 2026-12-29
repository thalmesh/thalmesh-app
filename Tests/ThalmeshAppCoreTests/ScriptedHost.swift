import Foundation
@testable import ThalmeshAppCore

/// A host for tests: pages and send outcomes are set by the test; it counts reads, and holds a read or a
/// send until the test releases it when asked to.
actor ScriptedHost: HostLink {
    nonisolated let id = HostID("t")
    var page = LinePage(lines: [], hasOlder: false)
    var olderPage = LinePage(lines: [], hasOlder: false)
    var reads = 0
    var olderBefore: [LineID] = []
    var sends: [OutgoingLine] = []
    var sendOutcomes: [SendError?] = []
    var failReads = false
    var holding = false
    private var held: [CheckedContinuation<Void, Never>] = []

    nonisolated func events() -> AsyncStream<HostEvent> {
        AsyncStream { $0.finish() }
    }

    func setPage(_ page: LinePage) {
        self.page = page
    }

    func setOlderPage(_ page: LinePage) {
        olderPage = page
    }

    func setSendOutcomes(_ outcomes: [SendError?]) {
        sendOutcomes = outcomes
    }

    func setFailReads(_ fail: Bool) {
        failReads = fail
    }

    /// From now on every read and send waits for `release()`.
    func hold() {
        holding = true
    }

    /// Lets every waiting call go on and stops holding.
    func release() {
        holding = false
        let waiting = held
        held = []
        for continuation in waiting {
            continuation.resume()
        }
    }

    var waitingCalls: Int { held.count }

    func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage {
        reads += 1
        await waitIfHolding()
        if failReads {
            throw SendError.offline
        }
        if let before {
            olderBefore.append(before)
            return olderPage
        }
        return page
    }

    func send(_ line: OutgoingLine) async throws {
        sends.append(line)
        await waitIfHolding()
        if !sendOutcomes.isEmpty, let error = sendOutcomes.removeFirst() {
            throw error
        }
    }

    func answer(_ answer: QuestionAnswer) async throws {}

    func decide(_ decision: PermissionDecision) async throws {}

    private func waitIfHolding() async {
        guard holding else {
            return
        }
        await withCheckedContinuation { held.append($0) }
    }
}

enum Lines {
    static let chat = ChatID(host: HostID("t"), session: "s")

    static func served(_ n: Int, minute: Double) -> ChatLine {
        ChatLine(
            id: LineID("l" + String(n)), chat: chat, author: .them, text: "line " + String(n),
            at: Date(timeIntervalSince1970: minute * 60))
    }

    static func page(_ numbers: [Int], hasOlder: Bool) -> LinePage {
        LinePage(lines: numbers.map { served($0, minute: Double($0)) }, hasOlder: hasOlder)
    }
}

/// Waits until `condition` holds on the main actor, at most `timeout`.
@MainActor
func waitUntil(timeout: Duration = .seconds(2), _ condition: () async -> Bool) async {
    let deadline = ContinuousClock.now + timeout
    while await !condition(), ContinuousClock.now < deadline {
        try? await Task.sleep(for: .milliseconds(2))
    }
}
