import Foundation
import SwiftData
import Testing

@testable import ExpenseTracker

@MainActor
struct ExpenseStoreTests {
    private struct DiskFull: Error {}

    private let container: ModelContainer
    private let shekel: Currency
    private let today: LocalDay

    init() throws {
        container = try Database.inMemory()
        shekel = try #require(Currency(code: "ILS"))
        today = try #require(LocalDay(year: 2026, month: 12, day: 31))
    }

    private func makeStore(failsToSave: Bool = false) -> ExpenseStore {
        ExpenseStore(
            context: container.mainContext,
            mainCurrency: shekel,
            today: { today },
            save: { context in
                if failsToSave { throw DiskFull() }
                try context.save()
            }
        )
    }

    private func draft(_ minorUnits: Int = 1250, note: String = "Lunch") -> ExpenseDraft {
        ExpenseDraft(amount: Money(minorUnits: minorUnits, currency: shekel), category: .food, day: today, note: note)
    }

    /// Reads with a new context, so that it sees only what was really saved.
    private func saved() throws -> [Expense] {
        try ModelContext(container).fetch(FetchDescriptor<Expense>())
    }

    // MARK: Saving

    @Test func addsAnExpense() throws {
        try makeStore().add(draft())

        let expense = try #require(try saved().first)
        #expect(try saved().count == 1)
        #expect(expense.amount == Money(minorUnits: 1250, currency: shekel))
        #expect(expense.mainAmountMinor == 1250)
        #expect(expense.category == .food)
        #expect(expense.day == today)
        #expect(expense.note == "Lunch")
    }

    @Test func editsAnExpense() throws {
        let store = makeStore()
        let expense = try store.add(draft())
        let id = expense.id
        let yesterday = try #require(LocalDay(year: 2026, month: 12, day: 30))
        try store.update(
            expense,
            with: ExpenseDraft(
                amount: Money(minorUnits: 900, currency: shekel), category: .transport, day: yesterday, note: "Bus"))

        let edited = try #require(try saved().first)
        #expect(try saved().count == 1)
        #expect(edited.id == id)
        #expect(edited.amount?.minorUnits == 900)
        #expect(edited.mainAmountMinor == 900)
        #expect(edited.category == .transport)
        #expect(edited.day == yesterday)
        #expect(edited.note == "Bus")
    }

    @Test func deletesOnlyTheChosenExpense() throws {
        let store = makeStore()
        let unwanted = try store.add(draft(note: "Unwanted"))
        try store.add(draft(note: "Keep"))
        try store.delete(unwanted)
        #expect(try saved().map(\.note) == ["Keep"])
    }

    // MARK: Refusing bad input

    @Test(arguments: [0, -1])
    func refusesAmountsThatAreNotPositive(minorUnits: Int) throws {
        #expect(throws: ExpenseStore.Failure.amountNotPositive) { try makeStore().add(draft(minorUnits)) }
        #expect(try saved().isEmpty)
    }

    @Test func refusesOtherCurrencies() throws {
        var dollars = draft()
        dollars.amount = Money(minorUnits: 100, currency: try #require(Currency(code: "USD")))
        #expect(throws: ExpenseStore.Failure.notInMainCurrency) { try makeStore().add(dollars) }
        #expect(try saved().isEmpty)
    }

    @Test func refusesTomorrowUntilMidnight() throws {
        let zone = TimeZone.gmt
        var now = try Date("2026-12-31T23:59:59Z", strategy: .iso8601)
        let store = ExpenseStore(
            context: container.mainContext, mainCurrency: shekel, today: { .today(now: now, in: zone) })
        var newYear = draft()
        newYear.day = try #require(LocalDay(year: 2027, month: 1, day: 1))

        #expect(throws: ExpenseStore.Failure.futureDay) { try store.add(newYear) }
        #expect(try saved().isEmpty)
        now.addTimeInterval(1)
        try store.add(newYear)
        #expect(try saved().count == 1)
    }

    @Test func limitsTheNoteAfterTrimmingIt() throws {
        let longest = String(repeating: "é", count: 200)
        try makeStore().add(draft(note: "  \(longest)\n"))
        #expect(try saved().map(\.note) == [longest])
        #expect(throws: ExpenseStore.Failure.noteTooLong(limit: 200)) {
            try makeStore().add(draft(note: longest + "x"))
        }
        #expect(try saved().count == 1)
    }

    @Test func aRefusedEditChangesNothing() throws {
        let expense = try makeStore().add(draft())
        #expect(throws: ExpenseStore.Failure.amountNotPositive) { try makeStore().update(expense, with: draft(0)) }
        #expect(expense.amountMinor == 1250)
        #expect(!container.mainContext.hasChanges)
    }

    // MARK: When saving fails

    @Test func aFailedAddIsUndone() throws {
        #expect(throws: ExpenseStore.Failure.notSaved) { try makeStore(failsToSave: true).add(draft()) }
        // A later save must not bring the failed expense back.
        try makeStore().add(draft(note: "Next"))
        #expect(try saved().map(\.note) == ["Next"])
    }

    @Test func aFailedEditIsUndone() throws {
        let expense = try makeStore().add(draft())
        #expect(throws: ExpenseStore.Failure.notSaved) {
            try makeStore(failsToSave: true).update(expense, with: draft(999, note: "Changed"))
        }
        #expect(expense.amountMinor == 1250, "The screen must not keep showing the unsaved amount")
        #expect(expense.note == "Lunch")
        try container.mainContext.save()
        #expect(try saved().map(\.amountMinor) == [1250])
    }

    @Test func aFailedDeleteIsUndone() throws {
        let expense = try makeStore().add(draft())
        #expect(throws: ExpenseStore.Failure.notSaved) { try makeStore(failsToSave: true).delete(expense) }
        try container.mainContext.save()
        #expect(try saved().map(\.note) == ["Lunch"])
    }
}
