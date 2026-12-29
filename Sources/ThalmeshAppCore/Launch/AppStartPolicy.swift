/// Decides between the first run screen and the shell: at launch, and whenever the paired hosts change (a host
/// paired in the Mac's Settings, the last host removed). Real hosts win over the demo: once a host is paired the
/// app shows the paired hosts, and the demo host only when the user turns it on again.
public enum AppStartPolicy {
    public static func atLaunch(demoChosen: Bool, pairedHosts: Int) -> AppStart {
        if pairedHosts > 0 {
            return .paired
        }
        return demoChosen ? .demo : .firstRun
    }

    /// The first paired host opens the shell with the real hosts, also from the demo. Removing the last host goes
    /// back to the first run screen, or keeps the demo when the app was showing only the demo.
    public static func afterHostsChanged(_ current: AppStart, pairedHosts: Int) -> AppStart {
        if pairedHosts > 0 {
            return .paired
        }
        return current == .demo ? .demo : .firstRun
    }

    /// Whether the demo host is connected: always in the demo, with paired hosts only when the user asked for it
    /// ("Show the demo host"), never on the first run screen.
    public static func showsDemoHost(_ start: AppStart, demoAlongside: Bool) -> Bool {
        switch start {
        case .demo:
            return true
        case .paired:
            return demoAlongside
        case .firstRun:
            return false
        }
    }
}
