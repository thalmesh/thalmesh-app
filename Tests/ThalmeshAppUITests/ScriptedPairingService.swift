import ThalmeshAppCore

/// A pairing service for the flow's tests: start answers after `startDelay`, reveal and cancel fail when told,
/// and `pending` answers what it was given. It counts the calls.
actor ScriptedPairingService: PairingService {
    nonisolated let isHardwareBacked = false
    private let startDelay: Duration
    private let revealError: DemoPairingError?
    private let cancelError: DemoPairingError?
    private let pendingStep: PairingStep?
    private(set) var starts = 0
    private(set) var cancels = 0

    init(
        startDelay: Duration = .zero,
        revealError: DemoPairingError? = nil,
        cancelError: DemoPairingError? = nil,
        pending: PairingStep? = nil
    ) {
        self.startDelay = startDelay
        self.revealError = revealError
        self.cancelError = cancelError
        pendingStep = pending
    }

    func start(scope: String, node: String) async throws -> String {
        starts += 1
        try await Task.sleep(for: startDelay)
        return "commitment"
    }

    func reveal(challenge: String) throws -> (request: String, code: String) {
        if let revealError {
            throw revealError
        }
        return ("request", "123456")
    }

    func complete(bundle: String) -> PairedHostItem {
        PairedHostItem(scope: "home", address: "hub.example.net:443")
    }

    func cancel() throws {
        cancels += 1
        if let cancelError {
            throw cancelError
        }
    }

    func pending() -> PairingStep? {
        pendingStep
    }

    func pairedHosts() -> [PairedHostItem] {
        []
    }

    func remove(scope: String) {}
}
