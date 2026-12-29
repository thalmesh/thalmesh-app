import Observation
import ThalmeshAppCore

/// The paired hosts as the hosts screens show them, read from a `PairingService`. `error` says why the last
/// read or removal failed; `onChange` hears the count after every read that worked.
@MainActor
@Observable
final class PairedHosts {
    private(set) var items: [PairedHostItem] = []
    private(set) var error: String?
    let service: any PairingService
    private let onChange: (Int) -> Void

    init(service: any PairingService, onChange: @escaping (Int) -> Void) {
        self.service = service
        self.onChange = onChange
    }

    func reload() async {
        do {
            items = try await service.pairedHosts()
            error = nil
            onChange(items.count)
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
