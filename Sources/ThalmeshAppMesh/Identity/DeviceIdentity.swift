import CryptoKit
import Foundation
import ThalmeshIdentity

/// Makes and loads this device's identity key, one per scope (contracts 1.2).
///
/// New keys go into the Secure Enclave when it is available. Where it is not (the simulator, Macs without one),
/// the key is a software key whose 32-byte scalar is kept in the secret store; `isHardwareBacked` says which kind
/// new keys are. A stored key is loaded as the kind it was made as.
public struct DeviceIdentity: Sendable {
    private enum Tag: UInt8 {
        case secureEnclave = 1
        case software = 2
    }

    private let store: any SecretStore
    /// Whether new keys are made in the Secure Enclave.
    public let isHardwareBacked: Bool

    /// `useSecureEnclave` defaults to whether this device has one; tests pass false.
    public init(store: any SecretStore, useSecureEnclave: Bool = SecureEnclave.isAvailable) {
        self.store = store
        self.isHardwareBacked = useSecureEnclave
    }

    /// Makes a new key for a scope and stores it, replacing any key the scope had.
    public func makeSigner(scope: String) throws -> any IdentitySigner {
        let signer: any IdentitySigner
        var stored: Data
        if isHardwareBacked {
            let key = try SecureEnclaveSigner()
            stored = Data([Tag.secureEnclave.rawValue])
            stored.append(key.dataRepresentation)
            signer = key
        } else {
            let key = SoftwareSigner()
            stored = Data([Tag.software.rawValue])
            stored.append(key.rawRepresentation)
            signer = key
        }
        try store.set(stored, for: SecretKeys.identity(scope))
        return signer
    }

    /// The stored key of a scope, nil when it has none.
    public func signer(scope: String) throws -> (any IdentitySigner)? {
        guard let stored = try store.data(for: SecretKeys.identity(scope)), let first = stored.first else {
            return nil
        }
        let body = Data(stored.dropFirst())
        do {
            switch Tag(rawValue: first) {
            case .secureEnclave:
                return try SecureEnclaveSigner(dataRepresentation: body)
            case .software:
                return try SoftwareSigner(scalar: body)
            case nil:
                throw PairingError.storedKeyUnreadable
            }
        } catch {
            throw PairingError.storedKeyUnreadable
        }
    }
}
