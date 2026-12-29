import Foundation
import Observation
import ThalmeshAppCore
import ThalmeshAppUI

/// Decides at launch what the app shows: the shell when a host is paired or the demo was chosen before, else
/// the first run screen. One per app, shared by its windows.
@MainActor
@Observable
final class AppSession {
    /// The UserDefaults key that remembers "Look around with a demo host".
    static let demoChosenKey = "demoChosen"

    private(set) var phase: AppPhase = .loading
    /// Whether the first run screen opens the pairing at once, for a pairing in progress before a restart.
    private(set) var resumesPairing = false
    let model = AppModel(cache: MemoryLineCache())
    let pairing = AppBootstrap.makePairing()
    private var loadStarted = false

    func load() async {
        guard !loadStarted else {
            return
        }
        loadStarted = true
        if AppBootstrap.isUITesting {
            if AppBootstrap.startsAtFirstRun {
                phase = .firstRun
            } else {
                showDemo()
            }
            return
        }
        if UserDefaults.standard.bool(forKey: Self.demoChosenKey) {
            showDemo()
            return
        }
        // A Keychain that cannot be read counts as nothing paired: pairing then says what is wrong.
        let hosts = (try? await pairing.pairedHosts()) ?? []
        if !hosts.isEmpty {
            phase = .shell
            return
        }
        resumesPairing = (try? await pairing.pending()) != nil
        phase = .firstRun
    }

    /// "Look around with a demo host": remembered, so the next launch goes straight to the demo.
    func chooseDemo() {
        if !AppBootstrap.isUITesting {
            UserDefaults.standard.set(true, forKey: Self.demoChosenKey)
        }
        showDemo()
    }

    func paired() {
        phase = .shell
    }

    private func showDemo() {
        AppBootstrap.connectDemo(to: model)
        phase = .shell
    }
}
