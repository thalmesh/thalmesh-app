import Foundation
import ThalmeshClient
import ThalmeshIdentity
import ThalmeshMessaging

/// The client of a scope and what keeps it supplied.
extension MeshRuntimeFactory {
    /// The client over an observed transport and SQLite stores in `folder`, with an empty roster until the first
    /// pull, the roster keeper and the epoch keeper.
    func makeParts(
        scope: PairedScope,
        config: ScopeConfig,
        signer: any IdentitySigner,
        root: RootKey,
        folder: ScopeFolder
    ) throws -> ScopeParts {
        let (reports, report) = AsyncStream.makeStream(of: Bool.self)
        let transport = ObservedTransport(inner: try makeTransport(config), report: { report.yield($0) })
        let empty = Roster.load(root: root, records: [], now: timing.now()).roster
        let vault = EpochKeyVault(scope: scope.scope, store: secrets)
        let inbox = try InboxStoreLocation.open(directory: folder.url)
        let outboxStore = try InboxStoreLocation.openOutbox(directory: folder.url)
        let sealer = EnvelopeSealer(node: scope.nodeID, signer: signer)
        let outbox = Outbox(sealer: sealer, roster: empty, store: outboxStore, transport: transport)
        let (inbound, inboundEnd) = AsyncStream.makeStream(of: InboundBody.self)
        let sink = InboundSink(continuation: inboundEnd)
        let receiver = Receiver(
            mailbox: scope.mailbox,
            roster: empty,
            keys: vault,
            store: inbox,
            sink: sink,
            ackSink: outbox)
        let batcher = AckBatcher(sealer: sealer, roster: empty, transport: transport)
        let hubRoster = HubRoster(transport: transport, root: root, pullLimit: timing.rosterPullLimit)
        return ScopeParts(
            client: ScopeClient(transport: transport, receiver: receiver, outbox: outbox, batcher: batcher, clock: timing.now),
            transport: transport,
            reports: reports,
            inbound: inbound,
            inboundEnd: inboundEnd,
            sink: sink,
            rosters: RosterKeeper(hubs: scope.hubs, roster: hubRoster, pull: rosterPull(config: config, root: root)),
            epochs: EpochKeeper(
                vault: vault,
                signer: signer,
                scope: scope.scope,
                nodeID: scope.nodeID,
                publisher: hubRoster,
                intervalMs: timing.rotationIntervalMs),
            folder: folder,
            closeStores: {
                await inbox.close()
                await outboxStore.close()
            })
    }

    /// Pulls one hub's roster records over a link of its own, closed after the pull.
    func rosterPull(config: ScopeConfig, root: RootKey) -> RosterKeeper.Pull {
        let makeTransport = makeTransport
        let limit = timing.rosterPullLimit
        return { hub in
            let transport = try makeTransport(MeshScopeConfig.only(hub, of: config))
            do {
                try await transport.connect()
                let pulled = try await HubRoster(transport: transport, root: root, pullLimit: limit).pull()
                await transport.close()
                return pulled.records
            } catch {
                await transport.close()
                throw error
            }
        }
    }
}
