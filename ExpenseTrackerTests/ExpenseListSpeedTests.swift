import SwiftData
import XCTest

@testable import ExpenseTracker

/// XCTest, because Swift Testing cannot measure speed.
final class ExpenseListSpeedTests: XCTestCase {
    @MainActor
    func testLoadingAndGroupingFiveThousandExpenses() throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        addTeardownBlock { try FileManager.default.removeItem(at: folder) }
        let container = try Database.open(in: folder)
        try SampleData.add(count: 5_000, to: container.mainContext)

        var slowest = Duration.zero
        measure {
            let time = ContinuousClock().measure {
                // A new context, so that every round reads from the disk.
                let expenses = try? ModelContext(container).fetch(FetchDescriptor(sortBy: Expense.newestFirst))
                XCTAssertEqual(ExpenseDay.groups(of: expenses ?? []).count, 1_000)
            }
            slowest = max(slowest, time)
        }
        // Far above the normal time, because test machines vary. It only catches a serious slowdown.
        XCTAssertLessThan(slowest, .seconds(2))
    }
}
