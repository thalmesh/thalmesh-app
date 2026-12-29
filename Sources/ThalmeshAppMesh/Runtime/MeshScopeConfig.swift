import Foundation
import ThalmeshClient

/// Builds the client configuration of a paired scope.
enum MeshScopeConfig {
    /// The hub CA's file name in the scope's folder.
    static let caFileName = "hub-ca.pem"

    /// The configuration of `scope`: its mailbox, every hub's `wss://` URLs in hub order, `credential`, and the
    /// hub CA written into `folder`, the only CA the hubs are checked against. Throws `noHubCA` when the pairing
    /// carried none, and `noHub` when no hub has a `wss://` URL.
    static func make(for scope: PairedScope, credential: NatsCredential, folder: ScopeFolder) throws -> ScopeConfig {
        guard let pem = scope.hubCAPem, !pem.isEmpty else {
            throw MeshRuntimeError.noHubCA
        }
        let hubURLs = urls(of: scope.hubs)
        guard !hubURLs.isEmpty else {
            throw MeshRuntimeError.noHub
        }
        return ScopeConfig(
            scope: scope.scope,
            mailbox: scope.mailbox,
            hubs: HubList(urls: hubURLs),
            credential: credential,
            rootCertificate: try folder.write(pem, to: caFileName))
    }

    /// `config` limited to the URLs of one hub, to pull that hub's roster.
    static func only(_ hub: PairedHub, of config: ScopeConfig) -> ScopeConfig {
        var one = config
        one.hubs = HubList(urls: urls(of: [hub]))
        return one
    }

    private static func urls(of hubs: [PairedHub]) -> [URL] {
        PairedHub.reachable(hubs).flatMap(\.appWebSocketURLs).compactMap(URL.init(string:))
    }
}
