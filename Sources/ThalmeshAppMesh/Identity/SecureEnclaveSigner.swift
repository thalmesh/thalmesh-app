import CryptoKit
import Foundation
import Security
import ThalmeshIdentity

/// An identity key in the Secure Enclave. The private key never leaves the enclave; what the app stores is
/// `dataRepresentation`, a handle that only this device's enclave can use.
///
/// The key has no biometric or passcode access control, by design: every signature would then ask for Face ID,
/// and the app signs on its own (epoch key records, messages). The app lock guards the app instead.
public struct SecureEnclaveSigner: IdentitySigner {
    private let privateKey: SecureEnclave.P256.Signing.PrivateKey

    /// Makes a new key in the enclave, usable after the first unlock (so the app can sign in the background) and
    /// only on this device.
    public init() throws {
        var error: Unmanaged<CFError>?
        guard let access = SecAccessControlCreateWithFlags(
            nil,
            kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly,
            [],
            &error)
        else {
            throw error.map { $0.takeRetainedValue() as Error } ?? KeychainError(status: errSecParam)
        }
        self.privateKey = try SecureEnclave.P256.Signing.PrivateKey(accessControl: access)
    }

    /// Loads a key from its stored handle.
    public init(dataRepresentation: Data) throws {
        self.privateKey = try SecureEnclave.P256.Signing.PrivateKey(dataRepresentation: dataRepresentation)
    }

    /// The handle to store; it is useless off this device.
    public var dataRepresentation: Data {
        privateKey.dataRepresentation
    }

    public var publicKey: IdentityPublicKey {
        IdentityPublicKey(key: privateKey.publicKey)
    }

    /// Signs `context || 0x00 || message` and returns r||s in its low-S form.
    public func sign(context: String, message: Data) throws -> Data {
        let sig = try privateKey.signature(for: SignatureCodec.input(context: context, message: message))
        return try SignatureCodec.normalize(sig.rawRepresentation)
    }
}
