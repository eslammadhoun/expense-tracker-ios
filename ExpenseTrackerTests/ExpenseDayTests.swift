import Foundation
import SwiftData
import Testing

@testable import ExpenseTracker

@MainActor
struct ExpenseDayTests {
    private let container: ModelContainer
    private let english = Locale(identifier: "en_US")

    init() throws {
        container = try Database.inMemory()
    }

    private func add(_ note: String, on number: Int, createdAt seconds: TimeInterval) throws {
        let shekel = try #require(Currency(code: "ILS"))
        let day = try #require(LocalDay(number: number))
        let draft = ExpenseDraft(amount: Money(minorUnits: 100, currency: shekel), day: day, note: note)
        container.mainContext.insert(Expense(draft, createdAt: Date(timeIntervalSince1970: seconds)))
    }

    @Test func groupsByDayWithTheNewestFirst() throws {
        try add("old day, added last", on: 20_261_201, createdAt: 9)
        try add("first", on: 20_261_224, createdAt: 1)
        try add("second", on: 20_261_224, createdAt: 2)
        try add("next year", on: 20_270_101, createdAt: 0)
        try container.mainContext.save()

        let sorted = try container.mainContext.fetch(FetchDescriptor<Expense>(sortBy: Expense.newestFirst))
        let groups = ExpenseDay.groups(of: sorted)
        #expect(groups.map(\.id) == [20_270_101, 20_261_224, 20_261_201])
        #expect(
            groups.map { $0.expenses.map(\.note) } == [["next year"], ["second", "first"], ["old day, added last"]])
    }

    @Test(arguments: [
        (20_270_101, "Today"), (20_261_231, "Yesterday"), (20_261_230, "Dec 30, 2026"), (20_270_102, "Jan 2, 2027"),
    ])
    func namesDaysRelativeToToday(number: Int, expected: String) throws {
        let today = try #require(LocalDay(year: 2027, month: 1, day: 1))
        #expect(ExpenseDay(id: number, expenses: []).title(today: today, locale: english) == expected)
    }
}
