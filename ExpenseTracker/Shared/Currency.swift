import Foundation

/// A currency the app supports.
///
/// Stored amounts depend on `decimals`, so the list is ours rather than the system's: iOS may use a different
/// number of decimals, or change it. Never change `decimals` for a released currency without migrating data.
nonisolated struct Currency: Hashable, Sendable {
    let code: String
    let decimals: Int

    static let supported = [
        Currency(code: "ILS", decimals: 2),
        Currency(code: "USD", decimals: 2),
        Currency(code: "EUR", decimals: 2),
        Currency(code: "GBP", decimals: 2),
        Currency(code: "JPY", decimals: 0),
        Currency(code: "SAR", decimals: 2),
        Currency(code: "AED", decimals: 2),
        Currency(code: "KWD", decimals: 3),
        Currency(code: "BHD", decimals: 3),
        Currency(code: "OMR", decimals: 3),
        Currency(code: "QAR", decimals: 2),
        Currency(code: "JOD", decimals: 3),
        Currency(code: "EGP", decimals: 2),
        Currency(code: "IQD", decimals: 3),
        Currency(code: "TRY", decimals: 2),
        Currency(code: "CAD", decimals: 2),
        Currency(code: "AUD", decimals: 2),
        Currency(code: "CHF", decimals: 2),
        Currency(code: "INR", decimals: 2),
        Currency(code: "CNY", decimals: 2),
    ]

    /// Private so that every `Currency` comes from the supported list.
    private init(code: String, decimals: Int) {
        self.code = code
        self.decimals = decimals
    }

    init?(code: String) {
        guard let currency = Self.supported.first(where: { $0.code == code }) else { return nil }
        self = currency
    }

    /// The name with its code, such as "US Dollar (USD)".
    func displayName(locale: Locale = .current) -> String {
        guard let name = locale.localizedString(forCurrencyCode: code) else { return code }
        return "\(name) (\(code))"
    }
}
