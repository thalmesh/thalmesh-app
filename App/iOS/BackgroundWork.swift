import UIKit

/// Lets work that starts as the app goes to the background finish: iOS suspends the app soon after, and a
/// background task asks for the little time the work needs (the mesh sending its waiting acks and closing).
@MainActor
enum BackgroundWork {
    /// Runs `work` under a background task that ends when it is done, or when iOS says time is up.
    static func run(_ work: @escaping @MainActor () async -> Void) {
        var task = UIBackgroundTaskIdentifier.invalid
        let finish = {
            if task != .invalid {
                UIApplication.shared.endBackgroundTask(task)
                task = .invalid
            }
        }
        task = UIApplication.shared.beginBackgroundTask(withName: "thalmesh-suspend", expirationHandler: finish)
        Task {
            await work()
            finish()
        }
    }
}
