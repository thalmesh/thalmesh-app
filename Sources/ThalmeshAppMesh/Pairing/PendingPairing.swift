import Foundation

/// A pairing in progress, as stored between its steps so that a restart resumes it (contracts 1.7): the request R
/// exactly as made, the one challenge it answered, and when it began. It holds no private key.
struct PendingPairing: Codable, Equatable {
    /// How long a pairing may take, in seconds.
    static let timeLimit: TimeInterval = 15 * 60
    /// How far the clock may be behind `createdAt` before the pairing counts as expired, in seconds.
    static let clockSkew: TimeInterval = 2 * 60

    /// The serialized JoinRequest.
    var request: Data
    /// The serialized JoinChallenge, once answered.
    var challenge: Data?
    var createdAt: Date

    /// Whether the pairing is past its time limit at `now`, or `now` is well before it began (a clock set back).
    func isExpired(at now: Date) -> Bool {
        let age = now.timeIntervalSince(createdAt)
        return age > Self.timeLimit || age < -Self.clockSkew
    }

    static func load(scope: String, from store: any SecretStore) throws -> PendingPairing? {
        guard let data = try store.data(for: SecretKeys.pending(scope)) else {
            return nil
        }
        return try JSONDecoder().decode(PendingPairing.self, from: data)
    }

    func save(scope: String, to store: any SecretStore) throws {
        try store.set(try JSONEncoder().encode(self), for: SecretKeys.pending(scope))
    }
}
