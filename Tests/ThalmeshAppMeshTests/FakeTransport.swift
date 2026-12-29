import Foundation
import ThalmeshClient
import ThalmeshMessaging

/// A transport without a network: it connects unless told to fail, pulls nothing, answers roster gets with an
/// empty roster and roster puts with ok, and counts what it was asked. Connects of a task that runs inside `holdsHere` can be held until released.
actor FakeTransport: MailboxTransport {
    let hubs: [URL]
    private let failing: Bool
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
    private var holding = false
    private var held: [CheckedContinuation<Void, Never>] = []

    init(hubs: [URL], failing: Bool) {
        self.hubs = hubs
        self.failing = failing
    }

    var connectedHub: URL? {
        link
    }

    /// How many connects wait for `releaseConnects()`.
    var heldConnects: Int {
        held.count
    }

    func holdConnects() {
        holding = true
    }

    func releaseConnects() {
        holding = false
        held.forEach { $0.resume() }
        held = []
    }

    func connect() async throws {
        connects += 1
        if holding, Self.holdsHere {
            await withCheckedContinuation { held.append($0) }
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

    func request(subject: String, payload: Data, timeout: TimeInterval) throws -> Data {
        guard link != nil else {
            throw ThalmeshClientError.notConnected
        }
        if subject.hasSuffix(".put") {
            puts += 1
            return try TMPutResult.with { $0.ok = true }.serializedData()
        }
        gets += 1
        return Data()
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
