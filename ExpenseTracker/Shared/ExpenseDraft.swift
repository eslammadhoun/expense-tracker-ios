/// What the user wants to save. `ExpenseStore` checks it before anything reaches the database.
nonisolated struct ExpenseDraft: Equatable, Sendable {
    var amount: Money
    var category: ExpenseCategory = .other
    var day: LocalDay
    var note = ""
}
