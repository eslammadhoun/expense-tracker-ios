import Foundation
import SwiftData
import Testing

@testable import ExpenseTracker

@MainActor
struct MainCurrencyStoreTests {
    private struct DiskFull: Error {}

    private let container: ModelContainer
    private let shekel: Currency
    private let dollar: Currency

    init() throws {
        container = try Database.inMemory()
        shekel = try #require(Currency(code: "ILS"))
        dollar = try #require(Currency(code: "USD"))
    }

    /// A store with a new context, like the one after restarting the app.
    private func reopenedState() -> MainCurrencyStore.State {
        MainCurrencyStore(context: ModelContext(container)).state
    }

    private func addExpense() throws {
        try ExpenseStore(context: container.mainContext, mainCurrency: shekel)
            .add(ExpenseDraft(amount: Money(minorUnits: 100, currency: shekel), day: .today()))
    }

    @Test func startsWithNoChoice() {
        #expect(reopenedState() == .notChosen)
    }

    @Test func remembersTheChoice() throws {
        let store = MainCurrencyStore(context: container.mainContext)
        try store.choose(shekel)
        #expect(store.state == .chosen(shekel))
        #expect(reopenedState() == .chosen(shekel))
    }

    @Test func canChangeWhileThereAreNoExpenses() throws {
        let store = MainCurrencyStore(context: container.mainContext)
        try store.choose(shekel)
        try store.choose(dollar)
        #expect(reopenedState() == .chosen(dollar))
        #expect(try container.mainContext.fetchCount(FetchDescriptor<AppSettings>()) == 1)
    }

    @Test func cannotChangeOnceExpensesExist() throws {
        let store = MainCurrencyStore(context: container.mainContext)
        try store.choose(shekel)
        try addExpense()
        #expect(throws: MainCurrencyStore.Failure.expensesExist) { try store.choose(dollar) }
        #expect(store.state == .chosen(shekel))
        #expect(reopenedState() == .chosen(shekel))
    }

    // MARK: When something is wrong

    @Test func aFailedFirstChoiceIsUndone() throws {
        let store = MainCurrencyStore(context: container.mainContext, save: { _ in throw DiskFull() })
        #expect(throws: MainCurrencyStore.Failure.notSaved) { try store.choose(shekel) }
        #expect(store.state == .notChosen)
        try container.mainContext.save()
        #expect(reopenedState() == .notChosen)
    }

    @Test func aFailedChangeIsUndone() throws {
        try MainCurrencyStore(context: container.mainContext).choose(shekel)
        let store = MainCurrencyStore(context: container.mainContext, save: { _ in throw DiskFull() })
        #expect(throws: MainCurrencyStore.Failure.notSaved) { try store.choose(dollar) }
        #expect(store.state == .chosen(shekel))
        let settings = try #require(try container.mainContext.fetch(FetchDescriptor<AppSettings>()).first)
        #expect(settings.mainCurrencyCode == "ILS")
        try container.mainContext.save()
        #expect(reopenedState() == .chosen(shekel))
    }

    @Test func neverAsksAgainWhenExpensesExist() throws {
        try addExpense()
        #expect(reopenedState() == .unreadable)
        #expect(throws: MainCurrencyStore.Failure.expensesExist) {
            try MainCurrencyStore(context: container.mainContext).choose(dollar)
        }
    }

    @Test func anUnknownSavedCurrencyIsNotGuessed() throws {
        container.mainContext.insert(AppSettings(mainCurrencyCode: "XXX"))
        try container.mainContext.save()
        #expect(reopenedState() == .notChosen)
        try addExpense()
        #expect(reopenedState() == .unreadable)
    }
}
