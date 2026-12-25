import Foundation
import SwiftData
import Testing

@testable import ExpenseTracker

@MainActor
struct ExpenseFormTests {
    private let english = Locale(identifier: "en_US")
    private let shekel: Currency
    private let today: LocalDay

    init() throws {
        shekel = try #require(Currency(code: "ILS"))
        today = try #require(LocalDay(year: 2026, month: 12, day: 25))
    }

    private func newForm(amount: String = "", currency: Currency? = nil) -> ExpenseForm {
        var form = ExpenseForm(currency: currency ?? shekel, today: today)
        form.input.amount = amount
        return form
    }

    private func expense(currency: Currency? = nil, day: LocalDay? = nil) -> Expense {
        Expense(
            ExpenseDraft(
                amount: Money(minorUnits: 123_450, currency: currency ?? shekel),
                category: .food, day: day ?? today, note: "Lunch"),
            createdAt: Date(timeIntervalSince1970: 0)
        )
    }

    // MARK: Starting values

    @Test func aNewFormIsEmptyAndCannotBeSaved() {
        let form = newForm()
        #expect(form.input == .init(amount: "", category: .other, day: today, note: ""))
        #expect(!form.hasChanges)
        #expect(form.draft(today: today, locale: english) == nil)
        #expect(form.amountProblem(locale: english) == nil, "Nothing is wrong before the user types")
    }

    @Test(arguments: [("en_US", "1234.50"), ("de_DE", "1234,50"), ("ar_EG", "١٢٣٤٫٥٠")])
    func editingStartsWithTheSavedValues(locale: String, amount: String) {
        let locale = Locale(identifier: locale)
        let form = ExpenseForm(editing: expense(), currency: shekel, today: today, locale: locale)
        #expect(form.input == .init(amount: amount, category: .food, day: today, note: "Lunch"))
        #expect(!form.hasChanges)
        #expect(form.draft(today: today, locale: locale)?.amount.minorUnits == 123_450)
    }

    /// Showing the number with a different currency would change what the expense is worth.
    @Test func anAmountInAnotherCurrencyMustBeTypedAgain() throws {
        let dollar: Currency = try #require(Currency(code: "USD"))
        let dollars = expense(currency: dollar)
        let form = ExpenseForm(editing: dollars, currency: shekel, today: today, locale: english)
        #expect(form.input.amount.isEmpty)
        #expect(form.draft(today: today, locale: english) == nil)
    }

    // MARK: Changes

    @Test func noticesAChangeToEachField() throws {
        let yesterday = try #require(today.previous)
        let changes: [(inout ExpenseForm.Input) -> Void] = [
            { $0.amount = "5" }, { $0.category = .fun }, { $0.day = yesterday }, { $0.note = "Bus" },
        ]
        for change in changes {
            var form = newForm()
            let original = form.input
            change(&form.input)
            #expect(form.hasChanges)
            form.input = original
            #expect(!form.hasChanges, "Undoing the change by hand leaves nothing to discard")
        }
    }

    // MARK: Problems

    @Test(arguments: [
        ("abc", "ILS", "Enter a number, such as 12.50."),
        ("0", "ILS", "The amount must be more than zero."),
        ("1.234", "ILS", "Use no more than 2 decimals."),
        ("1.2345", "KWD", "Use no more than 3 decimals."),
        ("1.5", "JPY", "JPY amounts have no decimals."),
        ("1000000000", "ILS", "The largest amount is 999,999,999."),
    ])
    func explainsWhyAnAmountIsRefused(text: String, code: String, message: String) throws {
        let currency: Currency = try #require(Currency(code: code))
        let form = newForm(amount: text, currency: currency)
        #expect(form.amountProblem(locale: english) == message)
        #expect(form.draft(today: today, locale: english) == nil)
    }

    @Test func clearingASavedAmountIsExplained() {
        var form = ExpenseForm(editing: expense(), currency: shekel, today: today, locale: english)
        form.input.amount = ""
        #expect(form.amountProblem(locale: english) == "Enter an amount.")
        #expect(form.draft(today: today, locale: english) == nil)
    }

    @Test func saysHowMuchOfTheNoteToRemove() {
        var form = newForm(amount: "5")
        form.input.note = "  " + String(repeating: "é", count: 200) + "\n"
        #expect(form.noteProblem == nil)
        #expect(form.draft(today: today, locale: english) != nil)

        form.input.note = String(repeating: "é", count: 203)
        #expect(form.noteProblem == "The note is too long. Characters to remove: 3")
        #expect(form.draft(today: today, locale: english) == nil)
    }

    @Test func refusesAFutureDay() throws {
        let tomorrow = try #require(LocalDay(year: 2026, month: 12, day: 26))
        var form = newForm(amount: "5")
        #expect(form.latestDay(today: today) == today)
        form.input.day = tomorrow
        #expect(form.dayProblem(today: today) == "The date can’t be in the future.")
        #expect(form.draft(today: today, locale: english) == nil)
        #expect(form.dayProblem(today: tomorrow) == nil)
    }

    /// After travelling west, today can be earlier than the day an expense was saved with.
    @Test func aSavedDayInTheFutureCanStay() throws {
        let tomorrow = try #require(LocalDay(year: 2026, month: 12, day: 26))
        var form = ExpenseForm(editing: expense(day: tomorrow), currency: shekel, today: today, locale: english)
        #expect(form.dayProblem(today: today) == nil)
        #expect(form.latestDay(today: today) == tomorrow)
        form.input.note = "Dinner"
        #expect(form.draft(today: today, locale: english)?.day == tomorrow)

        form.input.day = try #require(LocalDay(year: 2026, month: 12, day: 27))
        #expect(form.dayProblem(today: today) != nil)
    }

    /// VoiceOver reads this on the Save button.
    @Test func saysWhySaveIsOff() throws {
        var form = newForm()
        #expect(form.saveProblem(today: today, locale: english) == "Enter an amount.")
        form.input.amount = "0"
        #expect(form.saveProblem(today: today, locale: english) == "The amount must be more than zero.")
        form.input.amount = "5"
        #expect(form.saveProblem(today: today, locale: english) == nil)
        form.input.note = String(repeating: "x", count: 201)
        #expect(form.saveProblem(today: today, locale: english) == form.noteProblem)
        form.input.day = try #require(LocalDay(year: 2026, month: 12, day: 26))
        #expect(form.saveProblem(today: today, locale: english) == form.dayProblem(today: today))
    }

    // MARK: Saving

    @Test func givesTheStoreWhatWasTyped() throws {
        var form = newForm(amount: "12.5")
        form.input.category = .transport
        form.input.note = "Bus"
        let draft = try #require(form.draft(today: today, locale: english))
        #expect(
            draft
                == ExpenseDraft(
                    amount: Money(minorUnits: 1250, currency: shekel), category: .transport, day: today, note: "Bus"))
    }
}
