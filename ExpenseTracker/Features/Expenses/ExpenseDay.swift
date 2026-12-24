import Foundation

/// One section of the list: a day and its expenses.
struct ExpenseDay: Identifiable {
    let id: Int
    let expenses: [Expense]

    /// Groups expenses by day, latest day first. Within a day, expenses keep the order they were given in.
    static func groups(of expenses: [Expense]) -> [ExpenseDay] {
        Dictionary(grouping: expenses, by: \.dayNumber)
            .map { ExpenseDay(id: $0.key, expenses: $0.value) }
            .sorted { $0.id > $1.id }
    }

    func title(today: LocalDay, locale: Locale = .current) -> String {
        switch LocalDay(number: id) {
        case nil: String(localized: "Unknown date")
        case today: String(localized: "Today")
        case today.previous: String(localized: "Yesterday")
        case let day?: day.formatted(locale: locale)
        }
    }
}
