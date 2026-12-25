import XCTest

final class ExpenseFormUITests: XCTestCase {
    @MainActor
    private func launch(withSampleData: Bool = false) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchEnvironment["UI_TEST_DATABASE"] = UUID().uuidString
        if withSampleData { app.launchEnvironment["UI_TEST_SAMPLE_DATA"] = "1" }
        app.launch()
        return app
    }

    @MainActor
    private func expense(_ app: XCUIApplication, containing text: String) -> XCUIElement {
        app.buttons.matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
    }

    @MainActor
    func testAddingTheFirstExpense() {
        let app = launch()
        XCTAssertTrue(app.buttons["Continue"].waitForExistence(timeout: 30))
        app.buttons["Continue"].tap()
        XCTAssertTrue(app.staticTexts["No Expenses Yet"].waitForExistence(timeout: 10))
        app.buttons["Add Expense"].firstMatch.tap()

        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10), "The keypad opens without a tap")
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        app.typeText("12.5")
        XCTAssertTrue(app.buttons["Save"].wait(for: \.isEnabled, toEqual: true, timeout: 10))
        app.buttons["Save"].doubleTap()

        XCTAssertTrue(expense(app, containing: "12.50").waitForExistence(timeout: 10))
        let rows = app.buttons.matching(NSPredicate(format: "label CONTAINS '12.50'"))
        XCTAssertEqual(rows.count, 1, "A double tap adds one expense")
    }

    @MainActor
    func testEditingAnExpense() {
        let app = launch(withSampleData: true)
        XCTAssertTrue(expense(app, containing: "Lunch with Dana").waitForExistence(timeout: 30))
        expense(app, containing: "Lunch with Dana").tap()

        let amount = app.textFields["Amount"]
        XCTAssertTrue(amount.waitForExistence(timeout: 10))
        XCTAssertEqual(amount.value as? String, "45.00")
        amount.tap()
        amount.typeText("5")
        XCTAssertTrue(app.staticTexts["Use no more than 2 decimals."].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        amount.typeText(XCUIKeyboardKey.delete.rawValue + XCUIKeyboardKey.delete.rawValue + "9")
        app.buttons["Save"].tap()

        XCTAssertTrue(expense(app, containing: "45.09").waitForExistence(timeout: 10))
    }

    @MainActor
    func testCancelAsksOnlyWhenSomethingChanged() {
        let app = launch(withSampleData: true)
        XCTAssertTrue(app.buttons["Add Expense"].waitForExistence(timeout: 30))
        app.buttons["Add Expense"].tap()
        XCTAssertTrue(app.buttons["Cancel"].waitForExistence(timeout: 10))
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.navigationBars["New Expense"].waitForNonExistence(timeout: 10))

        app.buttons["Add Expense"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        app.typeText("77")
        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Discard Changes"].waitForExistence(timeout: 10))
        app.buttons["Discard Changes"].tap()
        XCTAssertTrue(app.navigationBars["New Expense"].waitForNonExistence(timeout: 10))
        XCTAssertFalse(expense(app, containing: "77.00").exists)
    }

    @MainActor
    func testSwipingAwayDoesNotLoseChanges() {
        let app = launch(withSampleData: true)
        XCTAssertTrue(app.buttons["Add Expense"].waitForExistence(timeout: 30))
        app.buttons["Add Expense"].tap()
        XCTAssertTrue(app.keyboards.firstMatch.waitForExistence(timeout: 10))
        app.typeText("77")

        let title = app.navigationBars["New Expense"]
        let start = title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5))
        start.press(forDuration: 0.1, thenDragTo: start.withOffset(CGVector(dx: 0, dy: 600)))

        app.buttons["Cancel"].tap()
        XCTAssertTrue(app.buttons["Discard Changes"].waitForExistence(timeout: 10), "The form is still open")
        XCTAssertEqual(app.textFields["Amount"].value as? String, "77")
    }
}
