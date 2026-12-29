/// What the app shows under the lock cover once it knows its hosts.
public enum AppStart: Equatable, Sendable {
    /// No host is paired and the demo was not chosen: the first run screen.
    case firstRun
    /// The shell with the demo host the user chose to look around with.
    case demo
    /// The shell with the paired hosts.
    case paired
}
