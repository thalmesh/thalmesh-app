import Foundation
import ThalmeshIdentity

/// Rotates this device's epoch key of one scope and publishes the newest. Each call runs the library's
/// rotation step: a key is made when there is none or the newest is `intervalMs` old, and the newest key's
/// record is published on every call. That put is idempotent, so a publish that failed, even before the app was
/// killed, goes out on the next call. One rotation runs at a time (the library asks that of each store); a
/// call that comes while one runs waits for it. Old keys go 8 days after their successor was published (the
/// library's `EpochRotation.retentionMs`).
actor EpochKeeper {
    private let vault: EpochKeyVault
    private let signer: any IdentitySigner
    private let scope: String
    private let nodeID: String
    private let publisher: any AsyncEpochKeyPublisher
    private let intervalMs: Int64
    private var running: Task<Void, any Error>?

    init(
        vault: EpochKeyVault,
        signer: any IdentitySigner,
        scope: String,
        nodeID: String,
        publisher: any AsyncEpochKeyPublisher,
        intervalMs: Int64
    ) {
        self.vault = vault
        self.signer = signer
        self.scope = scope
        self.nodeID = nodeID
        self.publisher = publisher
        self.intervalMs = intervalMs
    }

    /// Rotates when due and publishes the newest key. Throws what the store or the publish threw, and
    /// `CancellationError` when the caller was cancelled before it started.
    func rotate(now: Int64) async throws {
        try Task.checkCancellation()
        if let running {
            return try await running.value
        }
        let task = Task { [vault, signer, scope, nodeID, publisher, intervalMs] in
            _ = try await EpochRotation.rotate(
                store: vault,
                signer: signer,
                scope: scope,
                nodeID: nodeID,
                publisher: publisher,
                now: now,
                intervalMs: intervalMs)
        }
        running = task
        defer { running = nil }
        try await task.value
    }

    /// Cancels the rotation that runs, so a publish under way ends at once.
    func cancel() {
        running?.cancel()
    }
}
