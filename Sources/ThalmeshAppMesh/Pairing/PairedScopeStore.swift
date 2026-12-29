import Foundation

/// The scopes this device is paired with, kept as one JSON list in the secret store.
///
/// Changes to the list are serialized through one lock for the whole process, so two pairings that finish at the
/// same time cannot lose each other's entry. Callers make a store value wherever they need one.
public struct PairedScopeStore: Sendable {
    private static let lock = NSLock()
    private let store: any SecretStore

    public init(store: any SecretStore) {
        self.store = store
    }

    /// All paired scopes, in the order they were first saved.
    public func list() throws -> [PairedScope] {
        try Self.lock.withLock { try read() }
    }

    /// The paired scope with this id, nil when there is none.
    public func scope(_ id: String) throws -> PairedScope? {
        try list().first { $0.scope == id }
    }

    /// Saves a scope, replacing the one with the same id.
    public func save(_ paired: PairedScope) throws {
        try Self.lock.withLock {
            var all = try read()
            if let index = all.firstIndex(where: { $0.scope == paired.scope }) {
                all[index] = paired
            } else {
                all.append(paired)
            }
            try write(all)
        }
    }

    /// Forgets a scope, then deletes its identity key, NATS seed and any pending pairing. The list is updated
    /// first, so a failure never leaves a listed scope without its keys.
    public func remove(_ id: String) throws {
        try Self.lock.withLock {
            try write(try read().filter { $0.scope != id })
        }
        for key in SecretKeys.all(id) {
            try store.delete(key)
        }
    }

    private func read() throws -> [PairedScope] {
        guard let data = try store.data(for: SecretKeys.pairedScopes) else {
            return []
        }
        return try JSONDecoder().decode([PairedScope].self, from: data)
    }

    private func write(_ all: [PairedScope]) throws {
        try store.set(try JSONEncoder().encode(all), for: SecretKeys.pairedScopes)
    }
}
