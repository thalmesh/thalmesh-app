/// A pairing service in memory with fixed texts and codes, for previews and UI tests. It accepts exactly
/// `challenge` and `bundle` as the pasted texts; nothing survives the process.
public actor DemoPairingService: PairingService {
    /// The challenge text the demo accepts.
    public static let challenge = "demo-challenge"
    /// The bundle text the demo accepts.
    public static let bundle = "demo-bundle"
    /// The code the demo shows.
    public static let code = "123456"

    public nonisolated let isHardwareBacked: Bool
    private var hosts: [PairedHostItem]
    private var current: PairingStep?

    public init(hosts: [PairedHostItem] = [], isHardwareBacked: Bool = true) {
        self.hosts = hosts
        self.isHardwareBacked = isHardwareBacked
    }

    public func start(scope: String, node: String) throws -> String {
        guard Self.isToken(scope), Self.isToken(node) else {
            throw DemoPairingError.badName
        }
        let text = "demo-commitment-\(scope)-\(node)"
        current = .commitment(scope: scope, text: text)
        return text
    }

    public func reveal(challenge: String) throws -> (request: String, code: String) {
        guard case .commitment(let scope, _) = current else {
            throw DemoPairingError.noPending
        }
        guard challenge == Self.challenge else {
            throw DemoPairingError.badChallenge
        }
        let request = "demo-request-\(scope)"
        current = .code(scope: scope, request: request, code: Self.code)
        return (request, Self.code)
    }

    public func complete(bundle: String) throws -> PairedHostItem {
        guard case .code(let scope, _, _) = current else {
            throw DemoPairingError.noPending
        }
        guard bundle == Self.bundle else {
            throw DemoPairingError.badBundle
        }
        let host = PairedHostItem(scope: scope, address: "hub.example.net:443")
        hosts.removeAll { $0.scope == scope }
        hosts.append(host)
        current = nil
        return host
    }

    public func cancel() {
        current = nil
    }

    public func pending() -> PairingStep? {
        current
    }

    public func pairedHosts() -> [PairedHostItem] {
        hosts
    }

    public func remove(scope: String) {
        hosts.removeAll { $0.scope == scope }
    }

    private static func isToken(_ text: String) -> Bool {
        !text.isEmpty && text.unicodeScalars.allSatisfy {
            ("a"..."z").contains($0) || ("0"..."9").contains($0) || $0 == "-"
        }
    }
}
