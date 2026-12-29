import Foundation
import ThalmeshIdentity

/// Rotates this device's epoch key of one scope: when there is none or the newest is `intervalMs` old, and
/// again after a publish failed. One rotation runs at a time (the library asks that of each store); a call that
/// comes while one runs waits for it. Old keys go 8 days after their successor was published (the library's
/// `EpochRotation.retentionMs`).
actor EpochKeeper {
    private let vault: EpochKeyVault
    private let signer: any IdentitySigner
    private let scope: String
    private let nodeID: String
    private let publisher: any AsyncEpochKeyPublisher
    private let intervalMs: Int64
    private var running: Task<Void, any Error>?
    /// The last rotation did not publish, so the next call publishes even when no new key is due.
    private var unpublished = false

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

    /// Rotates and publishes when due. Throws what the store or the publish threw.
    func rotateIfDue(now: Int64) async throws {
        if let running {
            return try await running.value
        }
        guard try unpublished || EpochRotation.due(vault.list().keys, now: now, intervalMs: intervalMs) else {
            return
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
        do {
            try await task.value
            unpublished = false
        } catch {
            unpublished = true
            throw error
        }
    }
}
