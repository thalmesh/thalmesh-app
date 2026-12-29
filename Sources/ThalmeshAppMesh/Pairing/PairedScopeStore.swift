import Foundation

/// The scopes this device is paired with, kept as one JSON list in the secret store.
public struct PairedScopeStore: Sendable {
    private let store: any SecretStore

    public init(store: any SecretStore) {
        self.store = store
    }

    /// All paired scopes, in the order they were first saved.
    public func list() throws -> [PairedScope] {
        guard let data = try store.data(for: SecretKeys.pairedScopes) else {
            return []
        }
        return try JSONDecoder().decode([PairedScope].self, from: data)
    }

    /// The paired scope with this id, nil when there is none.
    public func scope(_ id: String) throws -> PairedScope? {
        try list().first { $0.scope == id }
    }

    /// Saves a scope, replacing the one with the same id.
    public func save(_ paired: PairedScope) throws {
        var all = try list()
        if let index = all.firstIndex(where: { $0.scope == paired.scope }) {
            all[index] = paired
        } else {
            all.append(paired)
        }
        try write(all)
    }

    /// Forgets a scope and deletes its identity key, NATS seed and any pending pairing.
    public func remove(_ id: String) throws {
        for key in SecretKeys.all(id) {
            try store.delete(key)
        }
        try write(try list().filter { $0.scope != id })
    }

    private func write(_ all: [PairedScope]) throws {
        try store.set(try JSONEncoder().encode(all), for: SecretKeys.pairedScopes)
    }
}
