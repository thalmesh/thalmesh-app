import ThalmeshAppUI

/// Allow on a permission card asks for Face ID or Touch ID (or the device's password). A device without a
/// passcode cannot confirm anyone, so Allow is refused there: a permission never goes out unconfirmed.
struct BiometricApprovalGate: ApprovalGate {
    func confirm(reason: String) async -> Bool {
        switch await DeviceAuth.confirm(reason: reason) {
        case .confirmed:
            return true
        case .cancelled, .noPasscode, .unavailable:
            return false
        }
    }
}
