import XCTest

/// Pairing from the first run screen against the demo pairing.
final class PairingFlowTests: UITestCase {
    override var launchArguments: [String] {
        ["-uiTesting", "-uiTestingFirstRun"]
    }

    @MainActor
    func testPairingFromFirstRunListsTheHost() {
        let pair = app.buttons["first-run-pair"]
        assertVisible(pair, "the first run screen")
        pair.tap()
        walkDemoPairing()

        app.tabBars.buttons["Hosts"].tap()
        assertVisible(text("demo-scope"), "the paired host in the Hosts tab")
    }
}
