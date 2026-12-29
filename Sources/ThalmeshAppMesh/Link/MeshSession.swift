import ThalmeshMessaging

/// The mesh as one paired scope's host link sees it: the verified messages that arrive, the link's state, and
/// sending. The app's real session is a thin adapter over a running `ScopeClient` (its delivery sink feeds
/// `inbound()`, `send` is `ScopeClient.send`); tests use a fake.
public protocol MeshSession: Sendable {
    /// The verified, opened bodies as they arrive, in lane order. Called once; the stream ends with the session.
    func inbound() async -> AsyncStream<TMBody>

    /// The session's state, the current one first. Called once; the stream ends with the session.
    func states() async -> AsyncStream<MeshSessionState>

    /// Seals `body` for `node` and hands it to the outbox. `body` carries kind, lane, class, payload and
    /// origin fields; the sender stamps the rest. Returns once the outbox took or refused it.
    func send(_ body: TMBody, to node: String) async -> MeshSendOutcome
}
