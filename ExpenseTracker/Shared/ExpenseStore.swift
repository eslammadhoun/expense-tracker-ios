import Foundation
import SwiftData

/// The only place that adds, edits or deletes expenses. Each call either saves completely or changes nothing.
@MainActor
final class ExpenseStore {
    enum Failure: Error, Equatable {
        case amountNotPositive
        case amountTooLarge
        case notInMainCurrency
        case futureDay
        case noteTooLong(limit: Int)
        case notSaved
    }

    static let longestNote = 200

    private let context: ModelContext
    let mainCurrency: Currency
    private let today: () -> LocalDay
    private let save: (ModelContext) throws -> Void

    /// `today` and `save` exist so that tests can control the date and make saving fail.
    init(
        context: ModelContext,
        mainCurrency: Currency,
        today: @escaping () -> LocalDay = { .today() },
        save: @escaping (ModelContext) throws -> Void = { try $0.save() }
    ) {
        self.context = context
        self.mainCurrency = mainCurrency
        self.today = today
        self.save = save
    }

    // Looks unnecessary, but without it the app can crash on iOS 18, where a Swift bug affects the automatic one.
    // `DeinitTests` checks this.
    nonisolated deinit {}

    @discardableResult
    func add(_ draft: ExpenseDraft) throws(Failure) -> Expense {
        let expense = Expense(try checked(draft), createdAt: .now)
        context.insert(expense)
        try saveOrUndo()
        return expense
    }

    func update(_ expense: Expense, with draft: ExpenseDraft) throws(Failure) {
        let restore = expense.apply(try checked(draft, savedDay: expense.day))
        try saveOrUndo(alsoUndo: restore)
    }

    /// Returns a copy that `restore` can bring back.
    @discardableResult
    func delete(_ expense: Expense) throws(Failure) -> DeletedExpense {
        let copy = DeletedExpense(expense)
        context.delete(expense)
        try saveOrUndo()
        return copy
    }

    func restore(_ deleted: DeletedExpense) throws(Failure) {
        // Deleting the last expense allows a new main currency, and then the old amount no longer fits.
        // An unknown currency was already a problem before deleting, so it comes back as it was.
        if let currency = Currency(code: deleted.currencyCode), currency != mainCurrency { throw .notInMainCurrency }
        context.insert(Expense(restoring: deleted))
        try saveOrUndo()
    }

    /// - Parameter savedDay: The day an edited expense already has. It is allowed even if it is in the future here,
    ///   which happens after travelling west.
    private func checked(_ draft: ExpenseDraft, savedDay: LocalDay? = nil) throws(Failure) -> ExpenseDraft {
        var draft = draft
        draft.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard draft.amount.minorUnits > 0 else { throw .amountNotPositive }
        guard !draft.amount.isTooLarge else { throw .amountTooLarge }
        // Converting other currencies arrives with the Currency feature. Until then totals would be wrong.
        guard draft.amount.currency == mainCurrency else { throw .notInMainCurrency }
        guard draft.day <= today() || draft.day == savedDay else { throw .futureDay }
        guard draft.note.count <= Self.longestNote else { throw .noteTooLong(limit: Self.longestNote) }
        return draft
    }

    private func saveOrUndo(alsoUndo restore: () -> Void = {}) throws(Failure) {
        do {
            try context.saveOrUndo(using: save, alsoUndo: restore)
        } catch {
            throw .notSaved
        }
    }
}
