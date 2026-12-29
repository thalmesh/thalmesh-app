import Foundation
import ThalmeshIdentity

/// This device's epoch keys of one scope, kept as one list in the secret store (the Keychain in the app). It is
/// the rotation's store and the receiver's key provider. A stored key that does not parse is reported and kept.
/// An entry of the stored list that does not decode, or a list that does not decode at all, is reported (as one
/// unreadable entry) and dropped by the next write; the entries that do decode stay. Failing closed would stop
/// every rotation for good, and the mail sealed to a lost key cannot be opened without it in any case.
final class EpochKeyVault: EpochKeyStore, EpochKeyProvider, @unchecked Sendable {
    private let lock = NSLock()
    private let store: any SecretStore
    private let key: String
    /// The parsed keys, so the receiver does not read the store for every message; dropped on each write.
    private var cached: (keys: [EpochKey], unreadable: [any Error])?

    init(scope: String, store: any SecretStore) {
        self.store = store
        self.key = SecretKeys.epochKeys(scope)
    }

    func list() throws -> (keys: [EpochKey], unreadable: [any Error]) {
        try lock.withLock {
            if let cached {
                return cached
            }
            let (stored, damaged) = try read()
            let keys = stored.compactMap(\.key)
            let lost = stored.count - keys.count + damaged
            let unreadable: [any Error] = Array(repeating: MeshRuntimeError.unreadableEpochKey, count: lost)
            cached = (keys, unreadable)
            return (keys, unreadable)
        }
    }

    func save(_ key: EpochKey) throws {
        try change { stored in
            stored.removeAll { $0.key?.id == key.id }
            stored.append(StoredEpochKey(key))
        }
    }

    func markSuperseded(_ id: KeyID, atUnixMs: Int64) throws {
        try change { stored in
            for index in stored.indices where stored[index].key?.id == id {
                stored[index].supersededAtUnixMs = atUnixMs
            }
        }
    }

    func delete(_ id: KeyID) throws {
        try change { stored in
            stored.removeAll { $0.key?.id == id }
        }
    }

    func epochKey(id: KeyID) -> EpochKey? {
        (try? list())?.keys.first { $0.id == id }
    }

    private func change(_ edit: (inout [StoredEpochKey]) -> Void) throws {
        try lock.withLock {
            var (stored, _) = try read()
            edit(&stored)
            cached = nil
            try store.set(try JSONEncoder().encode(stored), for: key)
        }
    }

    /// The stored entries that decode, and how many did not (one for a list that does not decode at all). A
    /// store error throws.
    private func read() throws -> (keys: [StoredEpochKey], damaged: Int) {
        guard let data = try store.data(for: key) else {
            return ([], 0)
        }
        do {
            let entries = try JSONDecoder().decode([Lossy<StoredEpochKey>].self, from: data)
            let keys = entries.compactMap(\.value)
            return (keys, entries.count - keys.count)
        } catch is DecodingError {
            ScopeRuntime.log.error("the stored epoch keys do not decode; they are replaced at the next write")
            return ([], 1)
        }
    }
}
