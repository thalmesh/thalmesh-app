/// What the app shows under the lock cover.
enum AppPhase: Equatable {
    /// Reading the paired hosts at launch.
    case loading
    /// No host is paired and the demo was not chosen.
    case firstRun
    /// The chats, the things and the hosts.
    case shell
}
