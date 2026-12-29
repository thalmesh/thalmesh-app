import XCTest

/// The pairing walk against the demo pairing service, which takes fixed texts and shows a fixed code. It starts
/// on the names step and ends after Done.
extension UITestCase {
    @MainActor
    func walkDemoPairing(scope name: String = "demo-scope") {
        let scope = app.textFields["scope-input"]
        assertVisible(scope, "the scope field")
        scope.tap()
        scope.typeText(name)
        app.buttons["names-continue"].tap()

        assertVisible(app.descendants(matching: .any)["commitment-text"], "the commitment to copy")
        enter("demo-challenge", into: app.textViews["challenge-input"])
        app.buttons["challenge-continue"].tap()

        assertVisible(app.descendants(matching: .any)["pairing-code"], "the code to compare")
        XCTAssertTrue(text("1 2 3 4 5 6").exists, "the code is read digit by digit")
        enter("demo-bundle", into: app.textViews["bundle-input"])
        app.buttons["bundle-continue"].tap()

        assertVisible(text("Connected to \(name)"), "the done screen")
        app.buttons["pairing-done"].tap()
    }

    @MainActor
    private func enter(_ value: String, into editor: XCUIElement, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(editor.waitForExistence(timeout: 10), "no editor", file: file, line: line)
        editor.tap()
        editor.typeText(value)
    }
}
