import Observation

/// The paired hosts as the hosts screens show them, read from a `PairingService`. `error` says why the last
/// read or removal failed.
@MainActor
@Observable
final class PairedHosts {
    private(set) var items: [PairedHostItem] = []
    private(set) var error: String?
    let service: any PairingService

    init(service: any PairingService) {
        self.service = service
    }

    func reload() async {
        do {
            items = try await service.pairedHosts()
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
    }

    func remove(_ host: PairedHostItem) async {
        do {
            try await service.remove(scope: host.scope)
            error = nil
        } catch {
            self.error = error.localizedDescription
        }
        await reload()
    }
}
