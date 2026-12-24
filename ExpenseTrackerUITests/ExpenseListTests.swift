import XCTest

final class ExpenseListTests: XCTestCase {
    @MainActor
    func testCurrencyCanBeChangedWhileThereAreNoExpenses() {
        let app = XCUIApplication()
        app.launchEnvironment["UI_TEST_DATABASE"] = UUID().uuidString
        app.launch()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 30))
        app.buttons["Continue"].tap()

        XCTAssertTrue(app.buttons["Change Currency"].waitForExistence(timeout: 10))
        app.buttons["Change Currency"].tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 10))
        app.buttons["US Dollar (USD)"].tap()
        app.buttons["Save"].tap()

        let description = app.staticTexts.containing(NSPredicate(format: "label CONTAINS 'US Dollar (USD)'"))
        XCTAssertTrue(description.firstMatch.waitForExistence(timeout: 10))
    }

    @MainActor
    func testListShowsExpensesAndHidesChangeCurrency() {
        let app = XCUIApplication()
        app.launchEnvironment["UI_TEST_DATABASE"] = UUID().uuidString
        app.launchEnvironment["UI_TEST_SAMPLE_DATA"] = "1"
        app.launch()

        // One label per row, so that VoiceOver reads the whole expense at once.
        let row = app.staticTexts.matching(
            NSPredicate(format: "label CONTAINS 'Food' AND label CONTAINS 'Lunch with Dana' AND label CONTAINS '45.00'")
        )
        XCTAssertTrue(row.firstMatch.waitForExistence(timeout: 30))
        XCTAssertFalse(app.buttons["Change Currency"].exists)
    }
}
