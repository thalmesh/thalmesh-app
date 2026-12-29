import XCTest

final class QuestionCardTests: UITestCase {
    @MainActor
    func testAnsweringRemovesTheCardAndKeepsComposerAndLastLine() {
        open("Juniper")
        let composer = app.textFields["composer"]
        assertVisible(app.buttons["Skip"], "the question card")
        assertVisible(composer, "the composer next to the card")

        app.buttons["release/2.4"].tap()
        app.buttons["Next"].tap()
        app.buttons["Skip"].tap()
        app.buttons["answer-send"].tap()

        XCTAssertTrue(app.buttons["answer-send"].waitForNonExistence(timeout: 10), "the card is gone")
        assertVisible(composer, "the composer after the card went")
        assertVisible(text("Before I push I need one answer."), "the last chat line")
    }
}
