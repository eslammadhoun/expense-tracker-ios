import Foundation
import Testing

@testable import ExpenseTracker

struct MoneyTests {
    private let english = Locale(identifier: "en_US")

    private func parse(_ text: String, _ code: String, locale: String = "en_US") throws -> Int {
        let currency = try #require(Currency(code: code))
        return try Money(parsing: text, currency: currency, locale: Locale(identifier: locale)).minorUnits
    }

    // MARK: Reading typed amounts

    @Test(arguments: [
        ("12.5", "USD", 1250), ("12.50", "ILS", 1250), ("12", "USD", 1200), ("0.01", "USD", 1),
        (".5", "USD", 50), ("5.", "USD", 500), ("  7 ", "USD", 700), ("007", "USD", 700),
        ("12.345", "KWD", 12345), ("100", "JPY", 100), ("0.1", "USD", 10),
    ])
    func readsValidAmounts(text: String, code: String, expected: Int) throws {
        #expect(try parse(text, code) == expected)
    }

    @Test func usesTheLocaleDecimalSeparator() throws {
        #expect(try parse("12,50", "EUR", locale: "de_DE") == 1250)
        #expect(throws: AmountError.notANumber) { try parse("12,50", "EUR") }
        #expect(throws: AmountError.notANumber) { try parse("1.234", "EUR", locale: "de_DE") }
    }

    @Test(arguments: ["en_US", "ar_EG"])
    func readsArabicDigits(locale: String) throws {
        #expect(try parse("١٢٫٥", "ILS", locale: locale) == 1250)
    }

    @Test(arguments: ["abc", "12a", "1.2.3", ".", "-", "--5", "1,234", "1 000", "$5", "1e3", "½", "5²"])
    func rejectsTextThatIsNotANumber(text: String) {
        #expect(throws: AmountError.notANumber) { try parse(text, "USD") }
    }

    @Test(arguments: ["", "   ", "\n"])
    func rejectsEmptyText(text: String) {
        #expect(throws: AmountError.empty) { try parse(text, "USD") }
    }

    @Test(arguments: ["0", "0.00", "-5", "\u{2212}5"])
    func rejectsZeroAndNegative(text: String) {
        #expect(throws: AmountError.notPositive) { try parse(text, "USD") }
    }

    @Test(arguments: [("12.345", "USD", 2), ("100.5", "JPY", 0), ("1.2345", "KWD", 3)])
    func rejectsTooManyDecimals(text: String, code: String, allowed: Int) {
        #expect(throws: AmountError.tooManyDecimals(allowed: allowed)) { try parse(text, code) }
    }

    @Test(arguments: ["USD", "JPY", "KWD"])
    func acceptsTheLargestAmountAndNothingAbove(code: String) throws {
        let currency = try #require(Currency(code: code))
        let largest = try Money(parsing: "999999999", currency: currency, locale: english)
        #expect(largest.formatted(locale: english).contains("999,999,999"))
        #expect(throws: AmountError.tooLarge) { try parse("1000000000", code) }
        #expect(throws: AmountError.tooLarge) { try parse(String(repeating: "9", count: 100), code) }
    }

    @Test func rejectsDecimalsAboveTheLargestAmount() {
        #expect(throws: AmountError.tooLarge) { try parse("999999999.01", "USD") }
    }

    // MARK: Text for editing

    /// Editing an expense without touching the amount must never change it, whatever the region.
    @Test(arguments: ["JPY", "ILS", "KWD"])
    func typedTextReadsBackAsTheSameAmountInEveryLocale(code: String) throws {
        let money = Money(minorUnits: 123_456_789, currency: try #require(Currency(code: code)))
        for identifier in Locale.availableIdentifiers {
            let locale = Locale(identifier: identifier)
            let text = money.typed(locale: locale)
            let readBack = try? Money(parsing: text, currency: money.currency, locale: locale)
            #expect(readBack == money, "\(identifier): \(text)")
        }
    }

    // MARK: Adding

    @Test func addsExactly() throws {
        let usd = try #require(Currency(code: "USD"))
        let sum = try Money(minorUnits: 10, currency: usd).adding(Money(minorUnits: 20, currency: usd))
        #expect(sum == Money(minorUnits: 30, currency: usd))
    }

    @Test func refusesToAddDifferentCurrencies() throws {
        let dollar = Money(minorUnits: 100, currency: try #require(Currency(code: "USD")))
        let shekel = Money(minorUnits: 100, currency: try #require(Currency(code: "ILS")))
        #expect(throws: CurrencyMismatch.self) { try dollar.adding(shekel) }
    }

    // MARK: Formatting

    @Test(arguments: [
        (1250, "USD", "$12.50"), (5, "USD", "$0.05"), (123_456, "ILS", "₪1,234.56"), (100, "JPY", "¥100"),
    ])
    func formatsWithTheCurrencyDecimals(minorUnits: Int, code: String, expected: String) throws {
        let money = Money(minorUnits: minorUnits, currency: try #require(Currency(code: code)))
        #expect(money.formatted(locale: english) == expected)
    }

    /// iOS shows no decimals for the Iraqi dinar by default, which would hide part of the stored amount.
    @Test(arguments: ["KWD", "IQD"])
    func formatsThreeDecimals(code: String) throws {
        let money = Money(minorUnits: 12345, currency: try #require(Currency(code: code)))
        #expect(money.formatted(locale: english).contains("12.345"))
    }
}
