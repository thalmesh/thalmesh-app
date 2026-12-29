/// How asking the device owner to confirm ended.
enum DeviceAuthResult: Equatable {
    case confirmed
    /// The user (or the system) dismissed the prompt; nothing is wrong, they can try again.
    case cancelled
    /// The device has no passcode, so there is nothing to confirm against.
    case noPasscode
    /// Anything else (biometry locked out, not available, ...), with the system's reason for the user.
    case unavailable(String)
}
