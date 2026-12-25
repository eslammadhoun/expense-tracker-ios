import OSLog
import Observation
import SwiftData

/// Reads and saves the user's main currency.
@MainActor
@Observable
final class MainCurrencyStore {
    enum State: Equatable {
        case notChosen
        case chosen(Currency)
        /// Expenses exist but their main currency cannot be read. Asking again could make old totals wrong.
        case unreadable
    }

    enum Failure: Error, Equatable {
        case expensesExist
        case notSaved
    }

    private(set) var state: State

    @ObservationIgnored private let context: ModelContext
    @ObservationIgnored private let save: (ModelContext) throws -> Void

    /// `save` exists so that tests can make saving fail.
    init(context: ModelContext, save: @escaping (ModelContext) throws -> Void = { try $0.save() }) {
        self.context = context
        self.save = save
        do {
            let code = try context.fetch(FetchDescriptor<AppSettings>()).first?.mainCurrencyCode
            if let currency = code.flatMap(Currency.init(code:)) {
                state = .chosen(currency)
            } else if try context.hasExpenses {
                Logger.database.error("Expenses exist, but their main currency is missing or unknown")
                state = .unreadable
            } else {
                state = .notChosen
            }
        } catch {
            Logger.database.failure("Reading the main currency", error)
            state = .unreadable
        }
    }

    // Looks unnecessary, but without it the app can crash on iOS 18, where a Swift bug affects the automatic one.
    // `DeinitTests` checks this.
    nonisolated deinit {}

    /// Saves the choice. It can be changed only while there are no expenses.
    func choose(_ currency: Currency) throws(Failure) {
        guard state != .chosen(currency) else { return }
        do {
            guard try !context.hasExpenses else { throw Failure.expensesExist }
            if let settings = try context.fetch(FetchDescriptor<AppSettings>()).first {
                let previous = settings.mainCurrencyCode
                settings.mainCurrencyCode = currency.code
                try context.saveOrUndo(using: save) { settings.mainCurrencyCode = previous }
            } else {
                context.insert(AppSettings(mainCurrencyCode: currency.code))
                try context.saveOrUndo(using: save) {}
            }
        } catch {
            throw error as? Failure ?? .notSaved
        }
        state = .chosen(currency)
    }
}

extension ModelContext {
    fileprivate var hasExpenses: Bool {
        get throws { try fetchCount(FetchDescriptor<Expense>()) > 0 }
    }
}
