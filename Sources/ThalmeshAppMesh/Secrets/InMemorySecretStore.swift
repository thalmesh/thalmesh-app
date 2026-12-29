import Foundation

/// A secret store in memory, for tests and previews. Nothing survives the process.
public final class InMemorySecretStore: SecretStore, @unchecked Sendable {
    private let lock = NSLock()
    private var values: [String: Data] = [:]

    public init() {}

    /// The keys that hold a value, sorted; lets tests check what was stored or removed.
    public var keys: [String] {
        lock.withLock { values.keys.sorted() }
    }

    public func data(for key: String) throws -> Data? {
        lock.withLock { values[key] }
    }

    public func set(_ data: Data, for key: String) throws {
        lock.withLock { values[key] = data }
    }

    public func delete(_ key: String) throws {
        lock.withLock { values[key] = nil }
    }
}
