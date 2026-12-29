import ThalmeshAppUI

/// Allow on a permission card asks for Face ID or Touch ID (or the device's password), and a second time when the request reaches outside the
/// agent's folders.
struct BiometricApprovalGate: ApprovalGate {
    func confirm(reason: String, twice: Bool) async -> Bool {
        guard await DeviceAuth.confirm(reason: reason) else {
            return false
        }
        guard twice else {
            return true
        }
        return await DeviceAuth.confirm(reason: "This reaches outside the agent's folders. Confirm once more.")
    }
}
