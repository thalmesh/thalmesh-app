import Foundation
import ThalmeshClient
import ThalmeshIdentity
import ThalmeshMessaging

/// Keeps the scope's verified roster: pulls every hub, joins the records the hubs that answered sent and
/// verifies the union against the pinned root (`HubRoster.evaluate`), so a revocation one hub has is not missed
/// because another was asked. One refresh runs at a time; a call that comes while one runs waits for it.
actor RosterKeeper {
    /// Pulls one hub's records.
    typealias Pull = @Sendable (PairedHub) async throws -> [TMSignedRecord]

    private let hubs: [PairedHub]
    private let roster: HubRoster
    private let pull: Pull
    private var running: Task<Roster, any Error>?
    /// The last verified roster, nil before the first refresh that a hub answered.
    private(set) var current: Roster?

    /// A keeper for `hubs` that verifies with `roster` (its transport is not used here) and pulls with `pull`.
    init(hubs: [PairedHub], roster: HubRoster, pull: @escaping Pull) {
        self.hubs = PairedHub.reachable(hubs)
        self.roster = roster
        self.pull = pull
    }

    /// Pulls every hub and returns the verified union. Throws the last error when no hub answered; the
    /// current roster then stays. Throws `CancellationError` when the caller was cancelled before it started
    /// or the refresh was cancelled by `cancel()`.
    func refresh(now: Int64) async throws -> Roster {
        try Task.checkCancellation()
        if let running {
            return try await running.value
        }
        let task = Task { [hubs, roster, pull] in
            var records: [TMSignedRecord] = []
            var answered = false
            var lastError: (any Error)?
            for hub in hubs {
                do {
                    records += try await pull(hub)
                    answered = true
                } catch {
                    try Task.checkCancellation()
                    lastError = error
                }
            }
            guard answered else {
                throw lastError ?? MeshRuntimeError.noHub
            }
            return roster.evaluate(Self.unique(records), now: now).roster
        }
        running = task
        defer { running = nil }
        let fresh = try await task.value
        current = fresh
        return fresh
    }

    /// Cancels the refresh that runs, so the pulls of its hubs end at once.
    func cancel() {
        running?.cancel()
    }

    /// The records once each, in the order first seen.
    private static func unique(_ records: [TMSignedRecord]) -> [TMSignedRecord] {
        var seen = Set<TMSignedRecord>()
        return records.filter { seen.insert($0).inserted }
    }
}
