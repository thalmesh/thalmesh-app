import XCTest

/// From the demo, the first real pairing switches to the real hosts and hides the demo host; the Hosts tab can
/// show it again.
final class DemoAfterPairingTests: UITestCase {
    @MainActor
    func testPairingFromTheDemoHidesTheDemoHostUntilTurnedOn() {
        app.tabBars.buttons["Hosts"].tap()
        assertVisible(text("Demo host"), "the demo host before pairing")
        app.buttons["hosts-pair"].tap()
        walkDemoPairing()

        assertVisible(text("demo-scope"), "the paired host")
        XCTAssertFalse(text("Demo host").exists, "the demo host is hidden after the first pairing")

        let toggle = app.switches["hosts-show-demo"]
        assertVisible(toggle, "Show the demo host")
        // The switch sits at the trailing edge of the row; tapping the label does not flip it on every iOS.
        toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.95, dy: 0.5)).tap()
        XCTAssertEqual(toggle.value as? String, "1", "the switch did not turn on")
        assertVisible(text("Demo host"), "the demo host shown again")
    }
}
