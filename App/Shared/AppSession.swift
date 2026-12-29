import Foundation
import Observation
import SwiftUI
import ThalmeshAppCore
import ThalmeshAppMesh
import ThalmeshAppUI

/// Decides what the app shows: the shell when a host is paired or the demo was chosen before, else the first
/// run screen (`AppStartPolicy`), at launch and when the paired hosts change; and whether the demo host is
/// connected (in the demo, or alongside paired hosts when the user turns it on); and the picture of the assistant
/// the paired hosts offered. One per app, shared by its windows.
@MainActor
@Observable
final class AppSession {
    /// The UserDefaults key that remembers "Look around with a demo host".
    static let demoChosenKey = "demoChosen"
    /// The UserDefaults key of "Show the demo host" next to paired hosts.
    static let demoAlongsideKey = "demoHostAlongside"

    /// Nil while the paired hosts are read at launch.
    private(set) var start: AppStart?
    /// Whether the first run screen opens the pairing at once, for a pairing in progress before a restart.
    private(set) var resumesPairing = false
    /// Why the paired hosts could not be read at launch (a Keychain the app may not use), for the first run screen.
    private(set) var problem: String?
    let model = AppModel(cache: MemoryLineCache())
    let pairing: any PairingService
    /// Connects each paired host's mesh link; nil under UI tests.
    private let links: MeshLinks?
    /// "Show the demo host" next to paired hosts; off after the first real pairing.
    private(set) var demoAlongside = !AppBootstrap.isUITesting
        && UserDefaults.standard.bool(forKey: AppSession.demoAlongsideKey)
    /// The picture of the assistant: the one the first paired host in the hosts list offered. Nil when none did,
    /// and always in the demo, so the avatar falls back to the assistant's initial.
    private(set) var assistantImage: Image?
    private let pictures = AppBootstrap.makePictures()
    private var pictureRead: Task<Void, Never>?
    private var loadStarted = false
    private var demoHost: HostID?

    init() {
        let links = AppBootstrap.makeLinks(for: model)
        self.links = links
        pairing = AppBootstrap.makePairing(
            beforeRemoving: { scope in await links?.release(scope) },
            removalFailed: { scope in await links?.keep(scope) })
    }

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
        do {
            hosts = try await pairing.pairedHosts().count
            if hosts == 0, !demoChosen {
                resumesPairing = try await pairing.pending() != nil
            }
        } catch {
            problem = error.localizedDescription
        }
        Task { await links?.reconcile() }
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
        Task { await links?.reconcile() }
        let next = AppStartPolicy.afterHostsChanged(start, pairedHosts: count)
        if start == .demo, next == .paired {
            // The demo is left for good: a relaunch must not go back to it once the hosts are gone again.
            forget(Self.demoChosenKey)
        }
        if next == .firstRun {
            // Back to the start: the next first pairing hides the demo host again.
            demoAlongside = false
            forget(Self.demoAlongsideKey)
        }
        show(next)
    }

    /// The app goes to the background: every mesh runtime sends what is waiting and closes.
    func suspendMesh() async {
        await links?.suspend()
    }

    /// The app is back in the foreground.
    func resumeMesh() async {
        await links?.resume()
    }

    private func forget(_ key: String) {
        if !AppBootstrap.isUITesting {
            UserDefaults.standard.removeObject(forKey: key)
        }
    }

    /// The "Show the demo host" switch for the hosts screens: only with paired hosts (in the demo it is always
    /// there, on the first run screen there is nothing to show it next to).
    var demoHostSetting: Binding<Bool>? {
        guard start == .paired else {
            return nil
        }
        return Binding { self.demoAlongside } set: { self.setDemoAlongside($0) }
    }

    /// "Show the demo host" next to paired hosts, remembered.
    func setDemoAlongside(_ on: Bool) {
        demoAlongside = on
        if !AppBootstrap.isUITesting {
            UserDefaults.standard.set(on, forKey: Self.demoAlongsideKey)
        }
        updateDemoHost()
    }

    private func show(_ next: AppStart) {
        start = next
        updateDemoHost()
        refreshAssistantImage()
    }

    /// The seam for the mesh: a paired host offered a picture of the assistant. Keeps it when it is a PNG or a
    /// JPEG small enough (`AssistantPicture`) and shows it when that host is the first with one. An offer from a
    /// scope that is not paired (any more) is ignored. Nothing calls this yet: no message from a host carries a
    /// picture so far.
    func hostOfferedAssistantPicture(_ data: Data, scope: String) async throws {
        let picture = try AssistantPicture(data)
        guard try await pairing.pairedHosts().contains(where: { $0.scope == scope }) else {
            return
        }
        try pictures.set(picture, forScope: scope)
        refreshAssistantImage()
    }

    /// Reads the picture of the assistant again; a newer read replaces one still running.
    private func refreshAssistantImage() {
        pictureRead?.cancel()
        pictureRead = Task { await readAssistantImage() }
    }

    private func readAssistantImage() async {
        var scopes: [String] = []
        if start == .paired {
            scopes = (try? await pairing.pairedHosts().map(\.scope)) ?? []
        }
        guard !Task.isCancelled else {
            return
        }
        assistantImage = firstImage(scopes: scopes)
    }

    /// The picture of the first of `scopes` that has one that decodes. One that does not is forgotten.
    private func firstImage(scopes: [String]) -> Image? {
        for scope in scopes {
            guard let picture = pictures.picture(forScope: scope) else {
                continue
            }
            if let image = AssistantPictureImage.image(picture) {
                return image
            }
            try? pictures.remove(scope: scope)
        }
        return nil
    }

    /// Connects or disconnects the demo host to match `AppStartPolicy.showsDemoHost`.
    private func updateDemoHost() {
        guard let start else {
            return
        }
        let wanted = AppStartPolicy.showsDemoHost(start, demoAlongside: demoAlongside)
        if wanted, demoHost == nil {
            demoHost = AppBootstrap.connectDemo(to: model)
        } else if !wanted, let host = demoHost {
            model.disconnect(host)
            demoHost = nil
        }
    }
}
