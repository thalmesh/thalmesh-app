import XCTest

final class SendAndPermissionTests: UITestCase {
    @MainActor
    func testSendingShowsTheLineAndTheDemoReply() {
        open("Quill")
        let composer = app.textFields["composer"]
        XCTAssertTrue(composer.waitForExistence(timeout: 10))
        composer.tap()
        composer.typeText("Hello Quill")
        app.buttons["composer-send"].tap()

        assertVisible(text("Hello Quill"), "the sent line")
        assertVisible(text("Quill is on it."), "the demo reply")
    }

    @MainActor
    func testDenyRemovesThePermissionCard() {
        open("Tern")
        let deny = app.buttons["Deny"]
        assertVisible(deny, "the permission card")
        deny.tap()
        XCTAssertTrue(deny.waitForNonExistence(timeout: 10), "the card is gone")
    }
}
