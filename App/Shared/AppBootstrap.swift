import Foundation
import ThalmeshAppCore
import ThalmeshAppMesh
import ThalmeshAppUI

/// Makes the app's parts: the pairing service and the demo host. Until the Thalmesh adapter exists, paired hosts
/// are listed but not connected; the demo host is connected when the user chose it.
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

    static func makePairing() -> any PairingService {
        if isUITesting {
            return DemoPairingService()
        }
        return MeshPairingService(store: KeychainSecretStore(service: keychainService), pictures: makePictures())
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
