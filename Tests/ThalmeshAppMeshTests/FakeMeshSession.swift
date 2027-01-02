import Foundation
import ThalmeshMessaging
@testable import ThalmeshAppMesh

/// A mesh session for tests: the test pushes arriving bodies and states, sets the outbox's answers, and reads
/// what was sent.
actor FakeMeshSession: MeshSession {
    private let inboundPair = AsyncStream.makeStream(of: InboundBody.self)
    private let statePair = AsyncStream.makeStream(of: MeshSessionState.self)
    private(set) var sent: [(body: TMBody, node: String)] = []
    private var outcomes: [MeshSendOutcome] = []
    private(set) var keys: [String?] = []
    private var onSend: (@Sendable () async -> Void)?

    func inbound() -> AsyncStream<InboundBody> {
        inboundPair.stream
    }

    func states() -> AsyncStream<MeshSessionState> {
        statePair.stream
    }

    func send(_ body: TMBody, to node: String, idempotencyKey: String?) async -> MeshSendOutcome {
        sent.append((body, node))
        keys.append(idempotencyKey)
        await onSend?()
        return outcomes.isEmpty ? .accepted : outcomes.removeFirst()
    }

    /// The outbox answers the next sends with these, then accepts.
    func setOutcomes(_ outcomes: [MeshSendOutcome]) {
        self.outcomes = outcomes
    }

    /// Runs `action` while each send is on its way, before the outbox answers.
    func setOnSend(_ action: @escaping @Sendable () async -> Void) {
        onSend = action
    }

    nonisolated func push(_ body: TMBody, settle: @escaping @Sendable (Bool) -> Void = { _ in }) {
        inboundPair.continuation.yield(InboundBody(body: body, settle: settle))
    }

    nonisolated func push(_ state: MeshSessionState) {
        statePair.continuation.yield(state)
    }

    /// A body of `kind` from a tab on `node`, carrying `payload`.
    static func body(_ kind: String, from node: String, tab: String = "", payload: Data) -> TMBody {
        TMBody.with {
            $0.kind = kind
            $0.node = node
            $0.from.tab = tab
            $0.payload = payload
            $0.envelopeID = Data((0..<16).map { _ in UInt8.random(in: 0...255) })
            $0.sentAtUnixMs = 1_700_000_000_000
        }
    }
}
