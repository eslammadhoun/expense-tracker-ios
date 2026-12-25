import Foundation

/// An exact amount, stored as a whole number of the currency's smallest unit: 12.50 USD is 1250.
nonisolated struct Money: Hashable, Sendable {
    let minorUnits: Int
    let currency: Currency

    func adding(_ other: Money) throws(CurrencyMismatch) -> Money {
        guard currency == other.currency else { throw CurrencyMismatch() }
        return Money(minorUnits: minorUnits + other.minorUnits, currency: currency)
    }

    func formatted(locale: Locale = .current) -> String {
        Decimal(sign: .plus, exponent: -currency.decimals, significand: Decimal(minorUnits))
            .formatted(
                .currency(code: currency.code)
                    .precision(.fractionLength(currency.decimals))
                    .locale(locale)
            )
    }

    /// The amount as the user would type it: no currency symbol or thousands separators, such as "1234.50".
    /// `init(parsing:currency:locale:)` reads it back.
    func typed(locale: Locale = .current) -> String {
        Decimal(sign: .plus, exponent: -currency.decimals, significand: Decimal(minorUnits))
            .formatted(
                .number
                    .precision(.fractionLength(currency.decimals))
                    .grouping(.never)
                    .locale(locale)
            )
    }
}

nonisolated struct CurrencyMismatch: Error {}

// MARK: - Reading typed amounts

nonisolated enum AmountError: Error, Equatable {
    case empty
    case notANumber
    case notPositive
    case tooManyDecimals(allowed: Int)
    case tooLarge
}

nonisolated extension Money {
    /// The largest amount for one expense, in whole units. It catches typing accidents and keeps totals within `Int`.
    static let largestAmount = 999_999_999

    var isTooLarge: Bool { minorUnits > Self.largestAmount * Self.minorUnitsPerWhole(currency) }

    /// Reads an amount typed by the user.
    ///
    /// Thousands separators are rejected, because "1,234" means different amounts in different countries.
    init(parsing text: String, currency: Currency, locale: Locale = .current) throws(AmountError) {
        var text = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { throw .empty }

        let isNegative = text.hasPrefix("-") || text.hasPrefix("\u{2212}")
        if isNegative { text.removeFirst() }

        // The Arabic decimal separator has only one meaning, so it is accepted in every locale.
        let separators = [locale.decimalSeparator ?? ".", "\u{066B}"]
        var whole: [Int] = []
        var fraction: [Int] = []
        var isAfterSeparator = false

        for character in text {
            if let digit = character.decimalDigit {
                if isAfterSeparator { fraction.append(digit) } else { whole.append(digit) }
            } else if separators.contains(String(character)), !isAfterSeparator {
                isAfterSeparator = true
            } else {
                throw .notANumber
            }
        }

        let typedDigits = whole + fraction
        guard !typedDigits.isEmpty else { throw .notANumber }
        guard !isNegative, typedDigits.contains(where: { $0 != 0 }) else { throw .notPositive }
        guard fraction.count <= currency.decimals else { throw .tooManyDecimals(allowed: currency.decimals) }

        // Checking the length before calculating means that long input cannot overflow `Int`.
        let significantWhole = whole.drop { $0 == 0 }
        guard significantWhole.count <= String(Self.largestAmount).count else { throw .tooLarge }

        let padding = Array(repeating: 0, count: currency.decimals - fraction.count)
        let minorUnits = (significantWhole + fraction + padding).reduce(0) { $0 * 10 + $1 }
        self.init(minorUnits: minorUnits, currency: currency)
        guard !isTooLarge else { throw .tooLarge }
    }

    private static func minorUnitsPerWhole(_ currency: Currency) -> Int {
        (0..<currency.decimals).reduce(1) { result, _ in result * 10 }
    }
}

nonisolated extension Character {
    /// 0 to 9 for a decimal digit in any script, such as "7" or "٧". Nil for "½", "²" or "五".
    fileprivate var decimalDigit: Int? {
        guard unicodeScalars.count == 1, unicodeScalars.first?.properties.numericType == .decimal else { return nil }
        return wholeNumberValue
    }
}
