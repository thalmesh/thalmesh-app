import Foundation
import ThalmeshClient
import ThalmeshMessaging

/// A transport without a network: it connects unless told to fail, pulls nothing, answers roster gets with
/// `records` (none by default) and roster puts with ok, and counts what it was asked. Connects (of a task
/// inside `holdsHere`, or of every task) and roster puts can be held until `releaseAll()`; a held call ends
/// with `CancellationError` when its task is cancelled.
actor FakeTransport: MailboxTransport {
    let hubs: [URL]
    private let failing: Bool
    private let records: [TMSignedRecord]
    private var link: URL?
    private(set) var connects = 0
    private(set) var fetches = 0
    private(set) var gets = 0
    private(set) var puts = 0
    private(set) var published = 0
    private(set) var closes = 0
    /// Set around a call to make its connects the ones `holdConnects()` holds, and not the client loop's.
    @TaskLocal static var holdsHere = false
    private(set) var flushes = 0
    private var holdingConnects = false
    private var holdingEveryConnect = false
    private var holdingPuts = false
    private(set) var heldConnects = 0
    private(set) var heldPuts = 0

    init(hubs: [URL], failing: Bool, holdingEveryConnect: Bool = false, records: [TMSignedRecord] = []) {
        self.hubs = hubs
        self.failing = failing
        self.records = records
        self.holdingConnects = holdingEveryConnect
        self.holdingEveryConnect = holdingEveryConnect
    }

    var connectedHub: URL? {
        link
    }

    func holdConnects(ofEveryTask: Bool = false) {
        holdingConnects = true
        holdingEveryConnect = ofEveryTask
    }

    func holdPuts() {
        holdingPuts = true
    }

    func releaseAll() {
        holdingConnects = false
        holdingPuts = false
    }

    func connect() async throws {
        connects += 1
        if holdingConnects, holdingEveryConnect || Self.holdsHere {
            heldConnects += 1
            defer { heldConnects -= 1 }
            while holdingConnects {
                try await Task.sleep(for: .milliseconds(5))
            }
        }
        guard !failing else {
            throw ThalmeshClientError.noHubReachable(scope: "scope-a", cause: nil)
        }
        link = hubs.first
    }

    func fetch() async throws -> [InboundMail] {
        guard link != nil else {
            throw ThalmeshClientError.notConnected
        }
        fetches += 1
        try await Task.sleep(for: .milliseconds(20))
        return []
    }

    func publish(subject: String, payload: Data, msgID: String) -> Bool {
        published += 1
        return false
    }

    func request(subject: String, payload: Data, timeout: TimeInterval) async throws -> Data {
        guard link != nil else {
            throw ThalmeshClientError.notConnected
        }
        if subject.hasSuffix(".put") {
            if holdingPuts {
                heldPuts += 1
                defer { heldPuts -= 1 }
                while holdingPuts {
                    try await Task.sleep(for: .milliseconds(5))
                }
            }
            puts += 1
            return try TMPutResult.with { $0.ok = true }.serializedData()
        }
        gets += 1
        return try TMRosterChunk.with { $0.records = records }.serializedData()
    }

    func flush() {
        flushes += 1
    }

    func returnHome() -> Bool {
        false
    }

    func close() {
        closes += 1
        link = nil
    }
}
