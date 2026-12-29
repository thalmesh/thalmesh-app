import ThalmeshMessaging

/// The runtime as the link's session: what the receiver delivers, the link's state, and sending through the
/// outbox.
extension ScopeRuntime: MeshSession {
    public func inbound() -> AsyncStream<TMBody> {
        parts.inbound
    }

    public func states() -> AsyncStream<MeshSessionState> {
        let (stream, continuation) = AsyncStream.makeStream(of: MeshSessionState.self)
        continuation.yield(tracker.state)
        if stopped {
            continuation.finish()
        } else {
            stateListener = continuation
        }
        return stream
    }

    /// Hands `body` to the outbox. Before the first roster it pulls one, since a message is sealed to the
    /// node's key that the roster names.
    public func send(_ body: TMBody, to node: String) async -> MeshSendOutcome {
        guard !stopped else {
            return .refused(MeshSendOutcome.stopped)
        }
        if await parts.rosters.current == nil {
            do {
                await parts.client.setRoster(try await parts.rosters.refresh(now: timing.now()))
            } catch {
                return .refused(MeshSendOutcome.noRoster)
            }
        }
        do {
            try await parts.client.send(body, to: node)
            return .accepted
        } catch {
            return MeshSendOutcome(refusing: error)
        }
    }
}
