#if DEBUG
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

        static func previewContainer() throws -> ModelContainer {
            let container = try Database.inMemory()
            try add(to: container.mainContext)
            return container
        }
    }
#endif
