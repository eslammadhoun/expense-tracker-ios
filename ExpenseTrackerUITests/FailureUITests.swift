import XCTest

/// What the user sees when the database fails. The app breaks its own test database, so the errors are real.
final class FailureUITests: XCTestCase {
    @MainActor
    private func launch(failing: String, withSampleData: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["UI_TEST_DATABASE"] = UUID().uuidString
        app.launchEnvironment["UI_TEST_FAILURE"] = failing
        if withSampleData { app.launchEnvironment["UI_TEST_SAMPLE_DATA"] = "1" }
        app.launch()
        return app
    }

    @MainActor
    func testAFailedReadDoesNotLookEmpty() {
        let app = launch(failing: "reads", withSampleData: true)
        XCTAssertTrue(app.staticTexts["Can’t Open Your Expenses"].waitForExistence(timeout: 30))
        XCTAssertTrue(app.navigationBars["Expenses"].exists, "The list failed, not opening the database")
        XCTAssertFalse(app.staticTexts["No Expenses Yet"].exists)
        XCTAssertFalse(app.buttons["Add Expense"].exists)
    }

    @MainActor
    func testAFailedSaveKeepsWhatWasTyped() {
        let app = launch(failing: "saves", withSampleData: true)
        XCTAssertTrue(app.buttons["Add Expense"].waitForExistence(timeout: 30))
        app.buttons["Add Expense"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        app.typeText("77")
        XCTAssertTrue(app.buttons["Save"].wait(for: \.isEnabled, toEqual: true, timeout: 10))
        app.buttons["Save"].tap()

        let alert = app.alerts["Couldn’t Save This Expense"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons.firstMatch.tap()
        XCTAssertEqual(app.textFields["Amount"].value as? String, "77")
        XCTAssertTrue(app.buttons["Save"].isEnabled, "The user can try again")
    }

    @MainActor
    func testAFailedCurrencyChoiceIsExplained() {
        let app = launch(failing: "saves")
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 30))
        app.buttons["Continue"].tap()

        let alert = app.alerts["Couldn’t Save Your Choice"]
        XCTAssertTrue(alert.waitForExistence(timeout: 10))
        alert.buttons.firstMatch.tap()
        XCTAssertTrue(app.buttons["Continue"].exists, "The user can try again")
    }
}
