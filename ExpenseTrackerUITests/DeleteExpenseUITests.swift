import XCTest

final class DeleteExpenseUITests: XCTestCase {
    @MainActor
    private func launch(_ environment: [String: String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment = environment
        app.launchEnvironment["UI_TEST_DATABASE"] = UUID().uuidString
        app.launch()
        return app
    }

    @MainActor
    private func lunch(_ app: XCUIApplication) -> XCUIElementQuery {
        app.buttons.matching(NSPredicate(format: "label CONTAINS 'Lunch with Dana'"))
    }

    @MainActor
    private func deleteLunch(_ app: XCUIApplication) {
        XCTAssertTrue(lunch(app).firstMatch.waitForExistence(timeout: 30))
        lunch(app).firstMatch.swipeLeft()
        // On a slow machine iOS can ignore a swipe that comes just as the list appears.
        if !app.buttons["Delete"].waitForExistence(timeout: 3) { lunch(app).firstMatch.swipeLeft() }
        XCTAssertTrue(app.buttons["Delete"].waitForExistence(timeout: 10))
        app.buttons["Delete"].tap()
        XCTAssertTrue(lunch(app).firstMatch.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testUndoBringsTheExpenseBackOnce() {
        let app = launch(["UI_TEST_SAMPLE_DATA": "1"])
        deleteLunch(app)
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5))
        app.buttons["Undo"].doubleTap()

        XCTAssertTrue(lunch(app).firstMatch.waitForExistence(timeout: 10))
        XCTAssertEqual(lunch(app).count, 1)
        XCTAssertTrue(app.buttons["Undo"].waitForNonExistence(timeout: 5))
    }

    @MainActor
    func testUndoDisappearsAndTheDeleteStays() {
        let app = launch(["UI_TEST_SAMPLE_DATA": "1"])
        deleteLunch(app)
        XCTAssertTrue(app.buttons["Undo"].waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["Undo"].waitForNonExistence(timeout: 20))

        // Without the sample data setting, so that the app opens what was saved.
        app.launchEnvironment["UI_TEST_SAMPLE_DATA"] = nil
        app.terminate()
        app.launch()
        XCTAssertTrue(
            app.buttons.matching(NSPredicate(format: "label CONTAINS 'Shoes'")).firstMatch
                .waitForExistence(timeout: 30))
        XCTAssertFalse(lunch(app).firstMatch.exists)
    }

    /// Checks that a long list opens and scrolls. The simulator reports only how long a scroll lasts, so run this on
    /// an iPhone to measure smoothness.
    @MainActor
    func testScrollingFiveThousandExpenses() {
        let app = launch(["UI_TEST_EXPENSE_COUNT": "5000"])
        XCTAssertTrue(app.staticTexts["Today"].waitForExistence(timeout: 60))
        let options = XCTMeasureOptions()
        options.iterationCount = 1
        measure(metrics: [XCTOSSignpostMetric.scrollDecelerationMetric], options: options) {
            app.swipeUp(velocity: .fast)
        }
        XCTAssertFalse(app.staticTexts["Today"].exists, "The list scrolled")
    }
}
