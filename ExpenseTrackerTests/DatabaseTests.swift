import Foundation
import SQLite3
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

    /// A newer version of the app could have saved values that this one doesn't know.
    @Test func neverGuessesUnknownSavedValues() throws {
        let shekel = try #require(Currency(code: "ILS"))
        try withTemporaryFolder { folder in
            do {
                let container = try Database.open(in: folder)
                try ExpenseStore(context: container.mainContext, mainCurrency: shekel)
                    .add(ExpenseDraft(amount: Money(minorUnits: 1250, currency: shekel), day: .today()))
            }
            var file: OpaquePointer?
            let path = folder.appending(path: "expenses.store").path(percentEncoded: false)
            try #require(sqlite3_open(path, &file) == SQLITE_OK)
            // SwiftData may still be closing the file.
            sqlite3_busy_timeout(file, 5_000)
            let change = "UPDATE ZEXPENSE SET ZCURRENCYCODE = 'XXX', ZCATEGORYNAME = 'pets', ZDAYNUMBER = 20260230"
            #expect(sqlite3_exec(file, change, nil, nil, nil) == SQLITE_OK)
            #expect(sqlite3_changes(file) == 1)
            sqlite3_close(file)

            let reopened = try Database.open(in: folder)
            let expense = try #require(try reopened.mainContext.fetch(FetchDescriptor<Expense>()).first)
            #expect(expense.amount == nil)
            #expect(expense.category == .other)
            #expect(ExpenseDay.groups(of: [expense]).first?.title(today: .today()) == "Unknown date")
        }
    }
}
