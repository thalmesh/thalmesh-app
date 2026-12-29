import ThalmeshClient

extension MeshSendOutcome {
    /// Said when a message cannot be sealed because no hub gave the scope's roster yet.
    static let noRoster = "The host cannot be reached right now. Try again in a moment."
    /// Said while the scope's mesh is suspended or not started.
    static let notRunning = "The host is not connected right now. Try again in a moment."
    /// Said after the scope's mesh was stopped.
    static let stopped = "This host is no longer connected."

    /// The refusal for what `ScopeClient.send` threw: a node the roster does not know or that has no key to
    /// seal to, a body that cannot be sealed, or an outbox that could not file it.
    init(refusing error: any Error) {
        switch error as? ThalmeshClient.SendError {
        case .unknownNode:
            self = .refused("This chat's machine is no longer part of the host.")
        case .noEpochKey:
            self = .refused("This chat's machine has no key to send to yet.")
        case .stampedField, .badBody:
            self = .refused("The message could not be sealed.")
        case nil:
            self = .refused("The message could not be saved for sending.")
        }
    }
}
