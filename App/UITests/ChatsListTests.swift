import XCTest

final class ChatsListTests: UITestCase {
    @MainActor
    func testAssistantFirstThenWaitingOnYou() {
        let assistant = row("Assistant")
        let linden = row("Linden")
        let tern = row("Tern")
        XCTAssertTrue(assistant.waitForExistence(timeout: 10))
        XCTAssertTrue(linden.waitForExistence(timeout: 10))
        XCTAssertTrue(tern.waitForExistence(timeout: 10))
        let header = app.staticTexts["Waiting on you"]
        XCTAssertTrue(header.waitForExistence(timeout: 10))
        XCTAssertLessThan(assistant.frame.minY, header.frame.minY)
        XCTAssertLessThan(header.frame.minY, linden.frame.minY)
        XCTAssertLessThan(linden.frame.minY, tern.frame.minY)
    }
}
