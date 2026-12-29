import AppKit
import SwiftUI
import ThalmeshAppCore
import ThalmeshAppUI

@main
struct ThalmeshMacApp: App {
    @State private var session = AppSession()
    @State private var lock = AppLock(enabled: !AppBootstrap.isUITesting, awayStartsWhenInactive: true)
    @State private var sleep = SleepObserver()
    @Environment(\.scenePhase) private var scenePhase

    var body: some Scene {
        WindowGroup {
            RootView(session: session, gate: BiometricApprovalGate(), lock: lock, coversWhenInactive: false)
                .frame(minWidth: 480, minHeight: 360)
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didResignActiveNotification)) { _ in
                    lock.appActiveChanged(false)
                }
                .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
                    lock.appActiveChanged(true)
                }
        }
        .onChange(of: scenePhase, initial: true) { _, phase in
            lock.scenePhaseChanged(to: phase)
            sleep.start(session)
        }
        Settings {
            Group {
                if lock.isLocked {
                    LockCover(message: lock.failure) { await lock.unlock() }
                } else {
                    HostsSettingsView(
                        model: session.model,
                        pairing: session.pairing,
                        demoHost: session.demoHostSetting
                    ) { count in
                        session.hostsChanged(count: count)
                    }
                }
            }
            .frame(minWidth: 420, minHeight: 280)
        }
    }
}
