import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testAppOpensToExpenses() {
        let app = XCUIApplication()
        app.launch()
        XCTAssertTrue(app.navigationBars["Expenses"].waitForExistence(timeout: 30))
    }
}
