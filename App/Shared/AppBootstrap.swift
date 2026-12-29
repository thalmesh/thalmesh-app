import Foundation
import ThalmeshAppCore
import ThalmeshAppMesh
import ThalmeshAppUI

/// Makes the app's parts: the pairing service, the keeper of the paired hosts' mesh links, and the demo host. The
/// demo host is connected when the user chose it; under UI tests there is no mesh.
@MainActor
enum AppBootstrap {
    /// `-uiTesting`, honoured in Debug builds only: the demo host answers fast, pairing is the demo's, and the
    /// app neither locks nor asks Face ID. A release build ignores the argument.
    #if DEBUG
    static let isUITesting = ProcessInfo.processInfo.arguments.contains("-uiTesting")
    /// `-uiTestingFirstRun` with `-uiTesting`: start at the first run screen instead of the demo shell.
    static let startsAtFirstRun = isUITesting && ProcessInfo.processInfo.arguments.contains("-uiTestingFirstRun")
    #else
    static let isUITesting = false
    static let startsAtFirstRun = false
    #endif

    /// The Keychain service all the app's secrets share.
    static let keychainService = "thalmesh.app"

    /// `beforeRemoving` hears the scope id of a host about to be removed, before its keys go; `removalFailed`
    /// hears it when the keys could not be deleted and the host stays paired.
    static func makePairing(
        beforeRemoving: @escaping @Sendable (String) async -> Void,
        removalFailed: @escaping @Sendable (String) async -> Void
    ) -> any PairingService {
        if isUITesting {
            return DemoPairingService()
        }
        return MeshPairingService(
            store: KeychainSecretStore(service: keychainService),
            pictures: makePictures(),
            beforeRemoving: beforeRemoving,
            removalFailed: removalFailed)
    }

    /// The keeper that connects every paired host to `model`; nil under UI tests, and when the folder for the
    /// hosts' files cannot be made (the paired hosts are then listed but not connected).
    static func makeLinks(for model: AppModel) -> MeshLinks? {
        guard !isUITesting else {
            return nil
        }
        let store = KeychainSecretStore(service: keychainService)
        guard let factory = try? MeshRuntimeFactory(secrets: store) else {
            return nil
        }
        return MeshLinks(model: model, maker: factory, scopes: { try PairedScopeStore(store: store).list() })
    }

    /// Where the pictures of the assistant the paired hosts offered are kept: in memory under UI tests, else in
    /// Application Support, where every store made here sees the same pictures.
    static func makePictures() -> any AssistantPictureStore {
        if isUITesting {
            return MemoryAssistantPictureStore()
        }
        let directory = URL.applicationSupportDirectory
            .appending(path: keychainService, directoryHint: .isDirectory)
            .appending(path: "AssistantPictures", directoryHint: .isDirectory)
        return FileAssistantPictureStore(directory: directory)
    }

    /// Connects a demo host and returns its id, for disconnecting it again.
    static func connectDemo(to model: AppModel) -> HostID {
        let demo = DemoHost(replyDelay: isUITesting ? .milliseconds(50) : .milliseconds(600))
        let summary = HostSummary(
            id: demo.id,
            name: "Demo host",
            detail: "Built into the app",
            state: .online(roundTripMs: nil))
        model.connect(demo, summary: summary)
        return demo.id
    }
}
