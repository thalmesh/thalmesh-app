import Foundation
import Testing
import ThalmeshClient
@testable import ThalmeshAppMesh

/// How the link's connects and pulls become the session's state.
@Suite struct MeshStateTrackerTests {
    let start = Date(timeIntervalSince1970: 1_800_000_000)

    @Test func aWorkingLinkIsConnectedAndFailuresTurnOfflineAfterTheGrace() {
        var tracker = MeshStateTracker(grace: 20)
        #expect(tracker.state == .connecting)
        #expect(tracker.succeeded() == .connected)
        #expect(tracker.succeeded() == nil)
        #expect(tracker.failed(at: start) == .connecting)
        #expect(tracker.failed(at: start + 10) == nil)
        #expect(tracker.failed(at: start + 20) == .offline(since: start))
        #expect(tracker.failed(at: start + 60) == nil)
        #expect(tracker.succeeded() == .connected)
        #expect(tracker.failed(at: start + 100) == .connecting)
    }

    @Test func theTransportReportsConnectsAndPullsButNotCancellation() async throws {
        let reports = Reports()
        let working = ObservedTransport(
            inner: FakeTransport(hubs: [URL(string: "wss://hub-a.example.net")!], failing: false),
            report: { reports.add($0) })
        try await working.connect()
        _ = try await working.fetch()
        let failing = ObservedTransport(
            inner: FakeTransport(hubs: [], failing: true),
            report: { reports.add($0) })
        await #expect(throws: (any Error).self) { try await failing.connect() }
        let cancelled = Task {
            withUnsafeCurrentTask { $0?.cancel() }
            _ = try await working.fetch()
        }
        _ = await cancelled.result
        #expect(reports.all == [true, true, false])
    }
}

/// What a transport reported, in order.
final class Reports: @unchecked Sendable {
    private let lock = NSLock()
    private var values: [Bool] = []

    var all: [Bool] {
        lock.withLock { values }
    }

    func add(_ value: Bool) {
        lock.withLock { values.append(value) }
    }
}
