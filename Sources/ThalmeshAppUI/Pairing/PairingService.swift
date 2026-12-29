/// Pairs this device with a host's scope by pasting codes (contracts 1.7, steps 1 to 6), and keeps the list of
/// paired hosts. One pairing runs at a time; the service remembers it between the steps and across a restart.
///
/// Errors carry a sentence the app shows as it is (`localizedDescription`).
public protocol PairingService: Sendable {
    /// Whether this device keeps its keys in the Secure Enclave (otherwise in its keychain).
    var isHardwareBacked: Bool { get }

    /// Step 1: begins pairing `scope` as the device `node` and returns the commitment to show to the approver.
    func start(scope: String, node: String) async throws -> String

    /// Step 3: takes the approver's challenge and returns the request to show and the six-digit code to compare.
    func reveal(challenge: String) async throws -> (request: String, code: String)

    /// Step 6: takes the approver's bundle, saves the paired host and ends the pairing.
    func complete(bundle: String) async throws -> PairedHostItem

    /// Abandons the pairing in progress and deletes what it made. Does nothing when none is in progress.
    func cancel() async throws

    /// The step to carry on at when a pairing is in progress (`.commitment` or `.code`), nil when none is.
    func pending() async throws -> PairingStep?

    /// The hosts this device is paired with.
    func pairedHosts() async throws -> [PairedHostItem]

    /// Forgets a paired host and deletes its keys.
    func remove(scope: String) async throws
}
