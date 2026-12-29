import Foundation

/// Small secrets the app keeps on this device, by key: identity key handles, NATS seeds, pending pairings and the
/// list of paired scopes. The app uses the Keychain; tests and previews use memory.
public protocol SecretStore: Sendable {
    /// The stored value, nil when there is none.
    func data(for key: String) throws -> Data?

    /// Stores a value, replacing any value under the same key.
    func set(_ data: Data, for key: String) throws

    /// Removes a value. Removing a missing key is not an error.
    func delete(_ key: String) throws

    /// The keys that hold a value, sorted.
    func keys() throws -> [String]
}
