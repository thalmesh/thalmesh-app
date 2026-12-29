import LocalAuthentication

/// Asks the system to confirm the user with Face ID or Touch ID, falling back to the device passcode. Nothing
/// is stored, so it never touches the Keychain.
enum DeviceAuth {
    static func confirm(reason: String) async -> DeviceAuthResult {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthentication, error: &error) else {
            return result(for: error)
        }
        do {
            let confirmed = try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
            return confirmed ? .confirmed : .cancelled
        } catch {
            return result(for: error)
        }
    }

    private static func result(for error: Error?) -> DeviceAuthResult {
        guard let error else {
            return .unavailable("The device could not confirm you.")
        }
        let nsError = error as NSError
        guard nsError.domain == LAErrorDomain else {
            return .unavailable(error.localizedDescription)
        }
        switch LAError.Code(rawValue: nsError.code) {
        case .passcodeNotSet:
            return .noPasscode
        case .userCancel, .systemCancel, .appCancel:
            return .cancelled
        default:
            return .unavailable(error.localizedDescription)
        }
    }
}
