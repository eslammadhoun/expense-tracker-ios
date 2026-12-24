import Testing

@testable import ExpenseTracker

struct CurrencyTests {
    @Test(arguments: [("ILS", 2), ("USD", 2), ("JPY", 0), ("KWD", 3), ("IQD", 3)])
    func hasTheRightDecimals(code: String, decimals: Int) throws {
        #expect(try #require(Currency(code: code)).decimals == decimals)
    }

    @Test func rejectsUnsupportedCodes() {
        #expect(Currency(code: "XXX") == nil)
        #expect(Currency(code: "usd") == nil)
    }

    @Test func listsEachCurrencyOnce() {
        #expect(Currency.supported.count == 20)
        #expect(Set(Currency.supported.map(\.code)).count == 20)
    }
}
