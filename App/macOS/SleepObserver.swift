import AppKit

/// Tells the session when the Mac goes to sleep and wakes: the mesh closes for the sleep and opens again after
/// it. While the Mac is awake the mesh stays connected, with or without a window or the app in front. One per
/// app; `start` does nothing after the first call.
@MainActor
final class SleepObserver {
    private var tokens: [any NSObjectProtocol] = []

    func start(_ session: AppSession) {
        guard tokens.isEmpty else {
            return
        }
        let center = NSWorkspace.shared.notificationCenter
        tokens = [
            center.addObserver(forName: NSWorkspace.willSleepNotification, object: nil, queue: .main) { _ in
                Task { @MainActor in await session.suspendMesh() }
            },
            center.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { _ in
                Task { @MainActor in await session.resumeMesh() }
            },
        ]
    }
}
