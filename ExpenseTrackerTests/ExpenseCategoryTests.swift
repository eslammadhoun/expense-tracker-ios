import Foundation
import Testing

@testable import ExpenseTracker

struct ExpenseCategoryTests {
    /// These names are in users' databases. Changing one would turn its expenses into "other".
    @Test func savedNamesDoNotChange() {
        #expect(
            ExpenseCategory.allCases.map(\.rawValue)
                == ["food", "transport", "home", "bills", "health", "shopping", "fun", "other"])
    }
}
