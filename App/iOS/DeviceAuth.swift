import LocalAuthentication

/// Asks the system to confirm the user with Face ID, falling back to the device passcode. Nothing is stored,
/// so it never touches the Keychain.
enum DeviceAuth {
    static func confirm(reason: String) async -> Bool {
        let context = LAContext()
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthentication, localizedReason: reason)
        } catch {
            return false
        }
    }
}
