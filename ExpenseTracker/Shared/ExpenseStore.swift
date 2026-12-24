import Foundation
import OSLog
import SwiftData

/// The only place that adds, edits or deletes expenses. Each call either saves completely or changes nothing.
@MainActor
final class ExpenseStore {
    enum Failure: Error, Equatable {
        case amountNotPositive
        case notInMainCurrency
        case futureDay
        case noteTooLong(limit: Int)
        case notSaved
    }

    static let longestNote = 200

    private let context: ModelContext
    private let mainCurrency: Currency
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

    @discardableResult
    func add(_ draft: ExpenseDraft) throws(Failure) -> Expense {
        let expense = Expense(try checked(draft), createdAt: .now)
        context.insert(expense)
        try saveOrUndo()
        return expense
    }

    func update(_ expense: Expense, with draft: ExpenseDraft) throws(Failure) {
        let restore = expense.apply(try checked(draft))
        // On iOS 18, rollback leaves the edited values in memory, so the screen would show an amount that isn't saved.
        try saveOrUndo(alsoUndo: restore)
    }

    func delete(_ expense: Expense) throws(Failure) {
        context.delete(expense)
        try saveOrUndo()
    }

    private func checked(_ draft: ExpenseDraft) throws(Failure) -> ExpenseDraft {
        var draft = draft
        draft.note = draft.note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard draft.amount.minorUnits > 0 else { throw .amountNotPositive }
        // Converting other currencies arrives with the Currency feature. Until then totals would be wrong.
        guard draft.amount.currency == mainCurrency else { throw .notInMainCurrency }
        guard draft.day <= today() else { throw .futureDay }
        guard draft.note.count <= Self.longestNote else { throw .noteTooLong(limit: Self.longestNote) }
        return draft
    }

    private func saveOrUndo(alsoUndo restore: () -> Void = {}) throws(Failure) {
        do {
            try save(context)
        } catch {
            restore()
            context.rollback()
            Logger(subsystem: "ExpenseTracker", category: "ExpenseStore")
                .error("Saving failed: \(error, privacy: .private)")
            throw .notSaved
        }
    }
}
