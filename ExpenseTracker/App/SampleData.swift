#if DEBUG
    import Foundation
    import SQLite3
    import SwiftData

    /// Expenses for previews and UI tests. Not part of the released app.
    enum SampleData {
        static func add(to context: ModelContext) throws {
            let shekel = Currency.supported[0]
            try MainCurrencyStore(context: context).choose(shekel)
            let store = ExpenseStore(context: context, mainCurrency: shekel)
            let today = LocalDay.today()
            let yesterday = today.previous ?? today
            let samples: [(Int, ExpenseCategory, LocalDay, String)] = [
                (4_500, .food, today, "Lunch with Dana"),
                (590, .transport, today, ""),
                (32_000, .bills, yesterday, "Electricity for November and December, including the late payment fee"),
                (99_999_999_900, .home, yesterday, "The largest amount allowed"),
                (12_990, .shopping, LocalDay(year: 2026, month: 3, day: 5) ?? today, "Shoes"),
            ]
            for (minorUnits, category, day, note) in samples {
                let amount = Money(minorUnits: minorUnits, currency: shekel)
                try store.add(ExpenseDraft(amount: amount, category: category, day: day, note: note))
            }
        }

        /// Many expenses, five a day, to check speed.
        static func add(count: Int, to context: ModelContext) throws {
            let shekel = Currency.supported[0]
            try MainCurrencyStore(context: context).choose(shekel)
            var day = LocalDay.today()
            for index in 0..<count {
                if index > 0, index.isMultiple(of: 5) { day = day.previous ?? day }
                let draft = ExpenseDraft(
                    amount: Money(minorUnits: 100 + index, currency: shekel),
                    category: ExpenseCategory.allCases[index % ExpenseCategory.allCases.count],
                    day: day,
                    note: index.isMultiple(of: 3) ? "Expense number \(index)" : ""
                )
                // Not through ExpenseStore, because saving thousands of times would take too long.
                context.insert(Expense(draft, createdAt: Date(timeIntervalSince1970: Double(count - index))))
            }
            try context.save()
        }

        /// Makes reading expenses fail, or adding an expense or a currency, to check what the user sees.
        static func breakDatabase(_ container: ModelContainer, _ failure: String) throws {
            let changes =
                failure == "reads"
                ? "DROP TABLE ZEXPENSE"
                : ["ZEXPENSE", "ZAPPSETTINGS"].map {
                    "CREATE TRIGGER FAIL_\($0) BEFORE INSERT ON \($0) BEGIN INSERT INTO MISSING VALUES (1); END;"
                }.joined()
            var file: OpaquePointer?
            defer { sqlite3_close(file) }
            let path = container.configurations.first?.url.path(percentEncoded: false)
            guard sqlite3_open(path, &file) == SQLITE_OK, sqlite3_exec(file, changes, nil, nil, nil) == SQLITE_OK
            else { throw CocoaError(.fileWriteUnknown) }
        }

        static func previewContainer() throws -> ModelContainer {
            let container = try Database.inMemory()
            try add(to: container.mainContext)
            return container
        }
    }
#endif
