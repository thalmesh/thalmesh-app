import ThalmeshAppUI

/// Allow on a permission card asks for Face ID or Touch ID (or the device's password). A device without a
/// passcode cannot confirm anyone, so Allow is refused there, with a notice saying why: a permission never goes
/// out unconfirmed.
struct BiometricApprovalGate: ApprovalGate {
    static let noPasscodeNotice = "Set a device passcode to allow permissions."

    func confirm(reason: String) async -> ApprovalAnswer {
        switch await DeviceAuth.confirm(reason: reason) {
        case .confirmed:
            return .confirmed
        case .cancelled:
            return .cancelled
        case .noPasscode:
            return .refused(Self.noPasscodeNotice)
        case .unavailable(let text):
            return .refused(text)
        }
    }
}
