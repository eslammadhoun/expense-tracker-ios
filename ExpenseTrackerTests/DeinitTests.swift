import SwiftData
import XCTest

@testable import ExpenseTracker

/// XCTest, because Swift Testing runs tests inside a task, and the crash happens only outside one.
final class DeinitTests: XCTestCase {
    /// On iOS 18.4 a Swift bug can crash the app when a main actor object is freed outside a task.
    @MainActor
    func testStoresCanBeFreedOutsideATask() throws {
        let container = try Database.inMemory()
        for _ in 0..<100 {
            _ = MainCurrencyStore(context: container.mainContext)
            _ = ExpenseStore(context: container.mainContext, mainCurrency: Currency.supported[0])
            _ = UndoableDelete()
        }
    }
}
