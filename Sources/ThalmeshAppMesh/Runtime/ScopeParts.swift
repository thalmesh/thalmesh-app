import Foundation
import ThalmeshClient
import ThalmeshMessaging

/// What a scope's runtime runs, as the factory built it.
struct ScopeParts: Sendable {
    /// The client over `transport` and the SQLite stores in `folder`.
    let client: ScopeClient
    /// The transport the client, the roster and the epoch key publisher share.
    let transport: any MailboxTransport
    /// Whether each connect and pull of `transport` worked.
    let reports: AsyncStream<Bool>
    /// The bodies the receiver delivers, and its end.
    let inbound: AsyncStream<InboundBody>
    let inboundEnd: AsyncStream<InboundBody>.Continuation
    /// Where the receiver waits for each body to be kept.
    let sink: InboundSink
    let rosters: RosterKeeper
    let epochs: EpochKeeper
    let folder: ScopeFolder
    /// Closes the SQLite stores.
    let closeStores: @Sendable () async -> Void
}
