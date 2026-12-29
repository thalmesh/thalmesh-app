import XCTest

/// Pairing from the first run screen against the demo pairing, which takes fixed texts and shows a fixed code.
final class PairingFlowTests: UITestCase {
    override var launchArguments: [String] {
        ["-uiTesting", "-uiTestingFirstRun"]
    }

    @MainActor
    func testPairingFromFirstRunListsTheHost() {
        let pair = app.buttons["first-run-pair"]
        assertVisible(pair, "the first run screen")
        pair.tap()

        let scope = app.textFields["scope-input"]
        assertVisible(scope, "the scope field")
        scope.tap()
        scope.typeText("demo-scope")
        app.buttons["names-continue"].tap()

        assertVisible(app.descendants(matching: .any)["commitment-text"], "the commitment to copy")
        enter("demo-challenge", into: app.textViews["challenge-input"])
        app.buttons["challenge-continue"].tap()

        assertVisible(app.descendants(matching: .any)["pairing-code"], "the code to compare")
        XCTAssertTrue(text("1 2 3 4 5 6").exists, "the code is read digit by digit")
        enter("demo-bundle", into: app.textViews["bundle-input"])
        app.buttons["bundle-continue"].tap()

        assertVisible(text("Connected to demo-scope"), "the done screen")
        app.buttons["pairing-done"].tap()

        app.tabBars.buttons["Hosts"].tap()
        assertVisible(text("demo-scope"), "the paired host in the Hosts tab")
    }

    private func enter(_ value: String, into editor: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(editor.waitForExistence(timeout: 10), "no editor", file: file, line: line)
        editor.tap()
        editor.typeText(value)
    }
}
