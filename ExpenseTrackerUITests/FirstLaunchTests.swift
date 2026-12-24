import XCTest

final class FirstLaunchTests: XCTestCase {
    @MainActor
    func testChoosingACurrencyHappensOnlyOnce() {
        let app = XCUIApplication()
        app.launchEnvironment["UI_TEST_DATABASE"] = UUID().uuidString
        app.launch()

        XCTAssertTrue(app.navigationBars["Currency"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.buttons["Israeli New Shekel (ILS)"].isSelected)

        // Leaving without choosing must ask again.
        app.terminate()
        app.launch()
        XCTAssertTrue(app.navigationBars["Currency"].waitForExistence(timeout: 30))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.navigationBars["Expenses"].waitForExistence(timeout: 10))

        app.terminate()
        app.launch()
        XCTAssertTrue(app.navigationBars["Expenses"].waitForExistence(timeout: 30))
        XCTAssertFalse(app.navigationBars["Currency"].exists)
    }
}
