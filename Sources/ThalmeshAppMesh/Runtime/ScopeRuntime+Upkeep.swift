import Foundation

/// The runtime's periodic work: the roster, starting the client once there is one, and the epoch key.
extension ScopeRuntime {
    /// Rounds until cancelled: every `rosterInterval` once a roster is known, every `retryDelay` before.
    func runUpkeep() async {
        while !Task.isCancelled {
            let known = await upkeepRound()
            do {
                try await timing.sleep(known ? timing.rosterInterval : timing.retryDelay)
            } catch {
                return
            }
        }
    }

    /// One round: a fresh roster for the client, the client started once there is one, and the epoch key
    /// replaced when due. Returns whether a roster is known.
    func upkeepRound() async -> Bool {
        let now = timing.now()
        do {
            await parts.client.setRoster(try await parts.rosters.refresh(now: now))
        } catch {
            Self.log.notice("no hub gave the roster: \(String(describing: error), privacy: .private)")
            if !clientRunning {
                note(false)
            }
            return await parts.rosters.current != nil
        }
        guard !Task.isCancelled else {
            return true
        }
        await startClient()
        await rotateIfDue(now: now)
        return true
    }

    /// Replaces and publishes the epoch key when due; a failure is tried again next round.
    private func rotateIfDue(now: Int64) async {
        do {
            try await parts.transport.connect()
            try await parts.epochs.rotateIfDue(now: now)
        } catch {
            Self.log.notice("epoch key not published: \(String(describing: error), privacy: .private)")
        }
    }
}
