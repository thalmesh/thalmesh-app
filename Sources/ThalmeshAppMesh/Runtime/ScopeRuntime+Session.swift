import ThalmeshMessaging

/// The runtime as the link's session: what the receiver delivers, the link's state, and sending through the
/// outbox.
extension ScopeRuntime: MeshSession {
    public func inbound() -> AsyncStream<InboundBody> {
        parts.inbound
    }

    /// The state now and each change. A second call ends the stream of the first.
    public func states() -> AsyncStream<MeshSessionState> {
        let (stream, continuation) = AsyncStream.makeStream(of: MeshSessionState.self)
        stateListener?.finish()
        stateListener = nil
        continuation.yield(tracker.state)
        if stopped {
            continuation.finish()
        } else {
            stateListener = continuation
        }
        return stream
    }

    /// Hands `body` to the outbox. Before the first roster it pulls one, since a message is sealed to the
    /// node's key that the roster names. Refused unless the runtime runs: a send opens the link, which
    /// `suspend()` and `stop()` closed. `suspend()` and `stop()` wait for a send under way.
    public func send(_ body: TMBody, to node: String, idempotencyKey: String? = nil) async -> MeshSendOutcome {
        guard active else {
            return .refused(stopped ? MeshSendOutcome.stopped : MeshSendOutcome.notRunning)
        }
        sendsInFlight += 1
        defer { sendEnded() }
        if await parts.rosters.current == nil {
            guard active else {
                return .refused(stopped ? MeshSendOutcome.stopped : MeshSendOutcome.notRunning)
            }
            do {
                await parts.client.setRoster(try await parts.rosters.refresh(now: timing.now()))
            } catch {
                return .refused(MeshSendOutcome.noRoster)
            }
        }
        guard active else {
            return .refused(stopped ? MeshSendOutcome.stopped : MeshSendOutcome.notRunning)
        }
        do {
            try await parts.client.send(body, to: node, idempotencyKey: idempotencyKey)
            return .accepted
        } catch {
            return MeshSendOutcome(refusing: error)
        }
    }
}
