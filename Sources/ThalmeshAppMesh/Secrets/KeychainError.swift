import Foundation
import Security

/// A Keychain call that failed, with its status code.
public struct KeychainError: LocalizedError, Equatable {
    /// The `OSStatus` the Keychain returned.
    public let status: OSStatus

    public var errorDescription: String? {
        let text = SecCopyErrorMessageString(status, nil) as String? ?? "unknown error"
        return "The Keychain refused the request: \(text) (\(status))."
    }
}
