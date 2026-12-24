import Foundation
import SwiftData
import Testing

@testable import ExpenseTracker

@MainActor
struct DatabaseTests {
    private func withTemporaryFolder(_ body: (URL) throws -> Void) throws {
        let folder = URL.temporaryDirectory.appending(path: UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: folder) }  // Cleanup only; a leftover folder is harmless.
        try body(folder)
    }

    @Test func keepsExpensesAfterReopening() throws {
        let shekel = try #require(Currency(code: "ILS"))
        try withTemporaryFolder { folder in
            do {
                let container = try Database.open(in: folder)
                try ExpenseStore(context: container.mainContext, mainCurrency: shekel)
                    .add(ExpenseDraft(amount: Money(minorUnits: 1250, currency: shekel), day: .today()))
            }
            let reopened = try Database.open(in: folder)
            #expect(try reopened.mainContext.fetch(FetchDescriptor<Expense>()).map(\.amountMinor) == [1250])
        }
    }

    @Test func reportsADamagedDatabaseWithoutDeletingIt() throws {
        try withTemporaryFolder { folder in
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            let file = folder.appending(path: "expenses.store")
            let damaged = Data(repeating: 0x41, count: 8192)
            try damaged.write(to: file)
            #expect(throws: (any Error).self) { try Database.open(in: folder) }
            #expect(try Data(contentsOf: file) == damaged)
        }
    }
}
