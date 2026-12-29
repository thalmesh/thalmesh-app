/// Where a pairing stands, one case per screen of the flow.
public enum PairingStep: Hashable, Sendable {
    /// The user names the scope and this device.
    case names
    /// The commitment is shown; the user pastes the approver's challenge.
    case commitment(scope: String, text: String)
    /// The request and the code are shown; the user compares codes and pastes the approver's bundle.
    case code(scope: String, request: String, code: String)
    /// Paired.
    case done(PairedHostItem)
}
