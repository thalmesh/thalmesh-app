/// The keys under which the app keeps its secrets. Scope ids are tokens (`[a-z0-9-]`), so the per-scope keys
/// never collide.
enum SecretKeys {
    /// The list of paired scopes.
    static let pairedScopes = "paired-scopes"

    /// The identity key of a scope: a Secure Enclave handle or a software scalar.
    static func identity(_ scope: String) -> String {
        "scope.\(scope).identity"
    }

    /// The NATS user seed of a scope.
    static func natsSeed(_ scope: String) -> String {
        "scope.\(scope).nats-seed"
    }

    /// This device's epoch keys of a scope.
    static func epochKeys(_ scope: String) -> String {
        "scope.\(scope).epoch-keys"
    }

    /// The pending pairing of a scope.
    static func pending(_ scope: String) -> String {
        "scope.\(scope).pending"
    }

    /// The scope whose pending pairing `key` holds, nil for any other key.
    static func pendingScope(_ key: String) -> String? {
        guard key.hasPrefix("scope."), key.hasSuffix(".pending") else {
            return nil
        }
        let scope = key.dropFirst("scope.".count).dropLast(".pending".count)
        return scope.isEmpty ? nil : String(scope)
    }

    /// Every per-scope key, for removing a scope.
    static func all(_ scope: String) -> [String] {
        [identity(scope), natsSeed(scope), epochKeys(scope), pending(scope)]
    }
}
