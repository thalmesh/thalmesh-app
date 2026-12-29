import Testing
import ThalmeshAppCore

@Suite struct AppStartPolicyTests {
    @Test func atLaunchPairedHostsWinThenTheDemoChoice() {
        #expect(AppStartPolicy.atLaunch(demoChosen: true, pairedHosts: 0) == .demo)
        #expect(AppStartPolicy.atLaunch(demoChosen: true, pairedHosts: 2) == .paired)
        #expect(AppStartPolicy.atLaunch(demoChosen: false, pairedHosts: 1) == .paired)
        #expect(AppStartPolicy.atLaunch(demoChosen: false, pairedHosts: 0) == .firstRun)
    }

    @Test func pairingElsewhereOpensTheShellAndRemovingTheLastHostGoesBack() {
        #expect(AppStartPolicy.afterHostsChanged(.firstRun, pairedHosts: 1) == .paired)
        #expect(AppStartPolicy.afterHostsChanged(.paired, pairedHosts: 0) == .firstRun)
        #expect(AppStartPolicy.afterHostsChanged(.paired, pairedHosts: 2) == .paired)
        #expect(AppStartPolicy.afterHostsChanged(.firstRun, pairedHosts: 0) == .firstRun)
    }

    @Test func theFirstRealPairingLeavesTheDemo() {
        #expect(AppStartPolicy.afterHostsChanged(.demo, pairedHosts: 1) == .paired)
        #expect(AppStartPolicy.afterHostsChanged(.demo, pairedHosts: 0) == .demo)
    }

    @Test func theDemoHostShowsInTheDemoOrWhenTurnedOnAgain() {
        #expect(AppStartPolicy.showsDemoHost(.demo, demoAlongside: false))
        #expect(!AppStartPolicy.showsDemoHost(.paired, demoAlongside: false))
        #expect(AppStartPolicy.showsDemoHost(.paired, demoAlongside: true))
        #expect(!AppStartPolicy.showsDemoHost(.firstRun, demoAlongside: true))
    }
}
