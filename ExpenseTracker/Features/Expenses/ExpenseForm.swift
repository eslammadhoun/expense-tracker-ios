import Foundation

/// What the user has typed in the add and edit form, whether it can be saved, and whether anything changed.
///
/// `ExpenseStore` checks the same rules again when saving. The form checks first so that it can explain a problem.
struct ExpenseForm {
    struct Input: Equatable {
        var amount: String
        var category: ExpenseCategory
        var day: LocalDay
        var note: String
    }

    let currency: Currency
    var input: Input
    private let original: Input
    /// Nil for a new expense.
    private let savedDay: LocalDay?

    /// An empty form for a new expense.
    init(currency: Currency, today: LocalDay) {
        self.init(
            currency: currency, original: Input(amount: "", category: .other, day: today, note: ""), savedDay: nil)
    }

    /// A form filled in from a saved expense. An amount or day that cannot be read must be entered again.
    init(editing expense: Expense, currency: Currency, today: LocalDay, locale: Locale = .current) {
        let amount = expense.amount.flatMap { $0.currency == currency ? $0.typed(locale: locale) : nil }
        self.init(
            currency: currency,
            original: Input(
                amount: amount ?? "",
                category: expense.category,
                day: expense.day ?? today,
                note: expense.note
            ),
            savedDay: expense.day
        )
    }

    private init(currency: Currency, original: Input, savedDay: LocalDay?) {
        self.currency = currency
        self.input = original
        self.original = original
        self.savedDay = savedDay
    }

    var hasChanges: Bool { input != original }

    /// The expense to save, or nil while there is a problem.
    func draft(today: LocalDay, locale: Locale = .current) -> ExpenseDraft? {
        guard let amount = try? parsedAmount(locale: locale).get(), dayProblem(today: today) == nil, noteProblem == nil
        else { return nil }
        return ExpenseDraft(amount: amount, category: input.category, day: input.day, note: input.note)
    }

    /// The last day the date picker offers. A saved expense can have a later one than today after travelling west.
    func latestDay(today: LocalDay) -> LocalDay {
        max(today, savedDay ?? today)
    }

    // MARK: - Problems to show

    /// Why the expense can't be saved, including an amount that was not typed yet. Nil if it can be.
    func saveProblem(today: LocalDay, locale: Locale = .current) -> String? {
        if case .failure(.empty) = parsedAmount(locale: locale) { return String(localized: "Enter an amount.") }
        return amountProblem(locale: locale) ?? dayProblem(today: today) ?? noteProblem
    }

    /// Nil if the amount is valid, or if it started empty and still is: nobody has made a mistake yet.
    func amountProblem(locale: Locale = .current) -> String? {
        guard case .failure(let error) = parsedAmount(locale: locale) else { return nil }
        switch error {
        case .empty:
            return original.amount.isEmpty ? nil : String(localized: "Enter an amount.")
        case .notANumber:
            let example = Money(minorUnits: 1250, currency: currency).typed(locale: locale)
            return String(localized: "Enter a number, such as \(example).")
        case .notPositive:
            return String(localized: "The amount must be more than zero.")
        case .tooManyDecimals(allowed: 0):
            return String(localized: "\(currency.code) amounts have no decimals.")
        case .tooManyDecimals(let allowed):
            return String(localized: "Use no more than \(allowed) decimals.")
        case .tooLarge:
            let largest = Money.largestAmount.formatted(.number.locale(locale))
            return String(localized: "The largest amount is \(largest).")
        }
    }

    /// A saved day in the future may stay, but a new one can't be chosen.
    func dayProblem(today: LocalDay) -> String? {
        input.day > today && input.day != savedDay ? String(localized: "The date can’t be in the future.") : nil
    }

    var noteProblem: String? {
        // The store trims the note before measuring it, so spaces at the ends don't count here either.
        let length = input.note.trimmingCharacters(in: .whitespacesAndNewlines).count
        let excess = length - ExpenseStore.longestNote
        return excess > 0 ? String(localized: "The note is too long. Characters to remove: \(excess)") : nil
    }

    private func parsedAmount(locale: Locale) -> Result<Money, AmountError> {
        Result { () throws(AmountError) in
            try Money(parsing: input.amount, currency: currency, locale: locale)
        }
    }
}
