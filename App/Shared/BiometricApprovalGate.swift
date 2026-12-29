import ThalmeshAppUI

/// Allow on a permission card asks for Face ID or Touch ID (or the device's password). A device without a
/// passcode has nothing to ask, so it lets the decision through, as the app lock does.
struct BiometricApprovalGate: ApprovalGate {
    func confirm(reason: String) async -> Bool {
        switch await DeviceAuth.confirm(reason: reason) {
        case .confirmed, .noPasscode:
            return true
        case .cancelled, .unavailable:
            return false
        }
    }
}
