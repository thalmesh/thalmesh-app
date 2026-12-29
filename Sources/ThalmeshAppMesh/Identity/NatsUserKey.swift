import Foundation
import NKeys
import ThalmeshClient

/// This device's NATS user nkey, one per scope (contracts 1.2): an ed25519 key whose seed stays in the secret
/// store and whose public key ("U...") goes into the join request. Never log or print a seed.
public enum NatsUserKey {
    /// Makes a new user nkey for a scope, stores its seed and returns its public key.
    public static func make(scope: String, store: any SecretStore) throws -> String {
        let pair = try KeyPair(keyPairType: .user)
        try store.set(Data(try pair.seed.utf8), for: SecretKeys.natsSeed(scope))
        return pair.publicKeyEncoded
    }

    /// The credential to connect with for a scope, nil when it has no seed.
    public static func credential(scope: String, store: any SecretStore) throws -> NatsCredential? {
        guard let seed = try store.data(for: SecretKeys.natsSeed(scope)) else {
            return nil
        }
        return .nkeySeed(String(decoding: seed, as: UTF8.self))
    }
}
