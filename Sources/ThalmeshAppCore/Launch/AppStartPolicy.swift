/// Decides between the first run screen and the shell: at launch, and whenever the paired hosts change (a host
/// paired in the Mac's Settings, the last host removed).
public enum AppStartPolicy {
    public static func atLaunch(demoChosen: Bool, pairedHosts: Int) -> AppStart {
        if demoChosen {
            return .demo
        }
        return pairedHosts > 0 ? .paired : .firstRun
    }

    /// The demo stays the demo; otherwise the first paired host opens the shell and removing the last one goes
    /// back to the first run screen.
    public static func afterHostsChanged(_ current: AppStart, pairedHosts: Int) -> AppStart {
        switch current {
        case .demo:
            return .demo
        case .firstRun, .paired:
            return pairedHosts > 0 ? .paired : .firstRun
        }
    }
}
