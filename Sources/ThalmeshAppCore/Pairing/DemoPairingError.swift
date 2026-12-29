import Foundation

/// Why the demo pairing refused a step.
public enum DemoPairingError: LocalizedError, Equatable {
    case badName
    case noPending
    case badChallenge
    case badBundle

    public var errorDescription: String? {
        switch self {
        case .badName:
            return "The scope or device name is not valid. Use lowercase letters, digits and dashes."
        case .noPending:
            return "No pairing is in progress. Start again."
        case .badChallenge:
            return "That is not the demo challenge. Paste \(DemoPairingService.challenge)."
        case .badBundle:
            return "That is not the demo approval. Paste \(DemoPairingService.bundle)."
        }
    }
}
