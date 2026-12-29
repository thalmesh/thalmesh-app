import Foundation

/// The runtime's periodic work: the roster, starting the client once there is one, and the epoch key.
extension ScopeRuntime {
    /// One round: a fresh roster for the client, the client started once there is one, and the epoch key
    /// published. Returns how long to wait for the next: `rosterInterval` once a roster is known, `retryDelay`
    /// before.
    func upkeepRound() async -> Duration {
        let now = timing.now()
        do {
            await parts.client.setRoster(try await parts.rosters.refresh(now: now))
        } catch {
            Self.log.notice("no hub gave the roster: \(String(describing: error), privacy: .private)")
            if !clientRunning, !Task.isCancelled {
                note(false)
            }
            return await parts.rosters.current != nil ? timing.rosterInterval : timing.retryDelay
        }
        guard !Task.isCancelled else {
            return timing.rosterInterval
        }
        await startClient()
        await rotate(now: now)
        return timing.rosterInterval
    }

    /// Publishes the epoch key, which is replaced first when due; a failure is tried again next round.
    private func rotate(now: Int64) async {
        guard !Task.isCancelled else {
            return
        }
        do {
            try await parts.transport.connect()
            try await parts.epochs.rotate(now: now)
        } catch {
            Self.log.notice("epoch key not published: \(String(describing: error), privacy: .private)")
        }
    }
}
