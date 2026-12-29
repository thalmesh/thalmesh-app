import Foundation
@testable import ThalmeshAppCore

/// A host for tests: pages and send outcomes are set by the test; it counts reads and can hold a send
/// until the test releases it.
actor ScriptedHost: HostLink {
    nonisolated let id = HostID("t")
    var page = LinePage(lines: [], hasOlder: false)
    var reads = 0
    var sends: [OutgoingLine] = []
    var sendOutcomes: [SendError?] = []
    var failReads = false

    nonisolated func events() -> AsyncStream<HostEvent> {
        AsyncStream { $0.finish() }
    }

    func setPage(_ page: LinePage) {
        self.page = page
    }

    func setSendOutcomes(_ outcomes: [SendError?]) {
        sendOutcomes = outcomes
    }

    func setFailReads(_ fail: Bool) {
        failReads = fail
    }

    func lines(in chat: ChatID, before: LineID?, limit: Int) async throws -> LinePage {
        reads += 1
        if failReads {
            throw SendError.offline
        }
        return page
    }

    func send(_ line: OutgoingLine) async throws {
        sends.append(line)
        if !sendOutcomes.isEmpty, let error = sendOutcomes.removeFirst() {
            throw error
        }
    }

    func answer(_ answer: QuestionAnswer) async throws {}

    func decide(_ decision: PermissionDecision) async throws {}
}

enum Lines {
    static let chat = ChatID(host: HostID("t"), session: "s")

    static func served(_ n: Int, minute: Double) -> ChatLine {
        ChatLine(
            id: LineID("l" + String(n)), chat: chat, author: .them, text: "line " + String(n),
            at: Date(timeIntervalSince1970: minute * 60))
    }
}
