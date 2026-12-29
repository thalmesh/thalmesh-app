/// What the device shows after it took the approver's challenge.
public struct PairingReveal: Equatable, Sendable {
    /// R, the join request, as base64url text for the approver.
    public let request: String
    /// The six-digit code the human compares with the approver's.
    public let sas: String
}
