import Foundation

/// Why a pairing step was refused, in sentences the app can show as they are.
public enum PairingError: LocalizedError, Equatable {
    /// The scope or node id is not a valid token.
    case badName
    /// The scope is already paired; remove it before pairing it again.
    case alreadyPaired(String)
    /// No pairing is in progress for the scope.
    case noPending
    /// The pairing is older than its time limit.
    case expired
    /// The pasted challenge is not a challenge.
    case badChallenge
    /// A different challenge was already answered for this pairing.
    case secondChallenge
    /// The bundle came before the challenge was answered.
    case notRevealed
    /// The pasted bundle is not a bundle.
    case badBundle
    /// The bundle is well formed but does not enrol this device.
    case bundleRefused
    /// The bundle names no hub with a `wss://` URL, so the app could not connect.
    case noReachableHub
    /// A stored identity key is in a form this app does not know.
    case storedKeyUnreadable

    public var errorDescription: String? {
        switch self {
        case .badName:
            return "The scope or device name is not valid. Use lowercase letters, digits and dashes."
        case .alreadyPaired(let scope):
            return "This device is already paired with \(scope). Remove it first to pair again."
        case .noPending:
            return "No pairing is in progress. Start again."
        case .expired:
            let minutes = Int(PendingPairing.timeLimit / 60)
            return "This pairing took longer than \(minutes) minutes and has expired. Start again."
        case .badChallenge:
            return "That is not a pairing challenge. Copy the whole challenge text and paste it again."
        case .secondChallenge:
            return "This pairing already answered a different challenge. Start again."
        case .notRevealed:
            return "Paste the challenge first, then the approval."
        case .badBundle:
            return "That is not a pairing approval. Copy the whole approval text and paste it again."
        case .bundleRefused:
            return "The approval does not match this pairing. Nothing was saved."
        case .noReachableHub:
            return "The approval names no hub this app can reach. Ask the approver to add a hub's wss:// address."
        case .storedKeyUnreadable:
            return "A stored key on this device cannot be read. Remove the scope and pair again."
        }
    }
}
