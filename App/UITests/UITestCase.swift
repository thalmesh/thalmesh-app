import XCTest

/// Launches the app against the demo host, fast and unlocked.
@MainActor
class UITestCase: XCTestCase {
    var app: XCUIApplication!

    /// The app's launch arguments; a test class that starts elsewhere adds its own.
    var launchArguments: [String] {
        ["-uiTesting"]
    }

    override func setUp() async throws {
        continueAfterFailure = false
        app = XCUIApplication()
        app.launchArguments = launchArguments
        app.launch()
    }

    /// The chats list row whose accessibility label starts with the title.
    func row(_ title: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", title + ",")).firstMatch
    }

    func open(_ title: String, file: StaticString = #filePath, line: UInt = #line) {
        let chat = row(title)
        XCTAssertTrue(chat.waitForExistence(timeout: 10), "no row for \(title)", file: file, line: line)
        chat.tap()
    }

    /// A chat line or text whose spoken label contains `label` (lines are read as "Speaker: text").
    func text(_ label: String) -> XCUIElement {
        app.descendants(matching: .any)
            .matching(NSPredicate(format: "label CONTAINS %@", label))
            .firstMatch
    }

    /// Whether the element is on screen and tappable.
    func assertVisible(_ element: XCUIElement, _ message: String, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), message + " (missing)", file: file, line: line)
        XCTAssertTrue(element.isHittable, message + " (not on screen)", file: file, line: line)
    }
}
