import Foundation
import Observation
import ThalmeshAppCore
import ThalmeshAppUI

/// Decides what the app shows: the shell when a host is paired or the demo was chosen before, else the first
/// run screen (`AppStartPolicy`), at launch and when the paired hosts change. One per app, shared by its windows.
@MainActor
@Observable
final class AppSession {
    /// The UserDefaults key that remembers "Look around with a demo host".
    static let demoChosenKey = "demoChosen"

    /// Nil while the paired hosts are read at launch.
    private(set) var start: AppStart?
    /// Whether the first run screen opens the pairing at once, for a pairing in progress before a restart.
    private(set) var resumesPairing = false
    /// Why the paired hosts could not be read at launch (a Keychain the app may not use), for the first run screen.
    private(set) var problem: String?
    let model = AppModel(cache: MemoryLineCache())
    let pairing = AppBootstrap.makePairing()
    private var loadStarted = false

    func load() async {
        guard !loadStarted else {
            return
        }
        loadStarted = true
        if AppBootstrap.isUITesting {
            show(AppBootstrap.startsAtFirstRun ? .firstRun : .demo)
            return
        }
        let demoChosen = UserDefaults.standard.bool(forKey: Self.demoChosenKey)
        var hosts = 0
        if !demoChosen {
            do {
                hosts = try await pairing.pairedHosts().count
                if hosts == 0 {
                    resumesPairing = try await pairing.pending() != nil
                }
            } catch {
                problem = error.localizedDescription
            }
        }
        show(AppStartPolicy.atLaunch(demoChosen: demoChosen, pairedHosts: hosts))
    }

    /// "Look around with a demo host": remembered, so the next launch goes straight to the demo.
    func chooseDemo() {
        if !AppBootstrap.isUITesting {
            UserDefaults.standard.set(true, forKey: Self.demoChosenKey)
        }
        show(.demo)
    }

    /// The paired hosts changed: paired on the first run screen or in the Mac's Settings, or one was removed.
    func hostsChanged(count: Int) {
        guard let start else {
            return
        }
        problem = nil
        resumesPairing = false
        show(AppStartPolicy.afterHostsChanged(start, pairedHosts: count))
    }

    private func show(_ next: AppStart) {
        if next == .demo, start != .demo {
            AppBootstrap.connectDemo(to: model)
        }
        start = next
    }
}
