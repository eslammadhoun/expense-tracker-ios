import Foundation
import SwiftData

typealias Expense = SchemaV1.Expense
typealias AppSettings = SchemaV1.AppSettings

/// The first database layout. Once a version is released, don't edit it: add a `SchemaV2` and a migration.
enum SchemaV1: VersionedSchema {
    static let versionIdentifier = Schema.Version(1, 0, 0)
    static var models: [any PersistentModel.Type] { [Expense.self, AppSettings.self] }

    /// A saved expense. Only `ExpenseStore` should create or change one.
    @Model
    final class Expense {
        private(set) var id: UUID
        private(set) var createdAt: Date
        private(set) var note: String
        /// The day as one number, such as 20261224, so that the database can sort and filter by it.
        private(set) var dayNumber: Int
        private(set) var categoryName: String
        private(set) var amountMinor: Int
        private(set) var currencyCode: String
        /// The amount in the main currency, used for totals. Equal to `amountMinor` until the Currency feature.
        private(set) var mainAmountMinor: Int

        init(_ draft: ExpenseDraft, createdAt: Date) {
            id = UUID()
            self.createdAt = createdAt
            note = draft.note
            dayNumber = draft.day.number
            categoryName = draft.category.rawValue
            amountMinor = draft.amount.minorUnits
            currencyCode = draft.amount.currency.code
            mainAmountMinor = draft.amount.minorUnits
        }

        /// Brings a deleted expense back exactly as it was.
        init(restoring copy: DeletedExpense) {
            id = copy.id
            createdAt = copy.createdAt
            note = copy.note
            dayNumber = copy.dayNumber
            categoryName = copy.categoryName
            amountMinor = copy.amountMinor
            currencyCode = copy.currencyCode
            mainAmountMinor = copy.mainAmountMinor
        }

        /// Returns a step that puts the previous values back.
        func apply(_ draft: ExpenseDraft) -> () -> Void {
            let previous = (note, dayNumber, categoryName, amountMinor, currencyCode, mainAmountMinor)
            note = draft.note
            dayNumber = draft.day.number
            categoryName = draft.category.rawValue
            amountMinor = draft.amount.minorUnits
            currencyCode = draft.amount.currency.code
            mainAmountMinor = draft.amount.minorUnits
            return { [self] in
                (note, dayNumber, categoryName, amountMinor, currencyCode, mainAmountMinor) = previous
            }
        }
    }

    /// Settings that saved amounts depend on, kept with them in the database. There is at most one.
    /// Only `MainCurrencyStore` should create or change it.
    @Model
    final class AppSettings {
        var mainCurrencyCode: String

        init(mainCurrencyCode: String) {
            self.mainCurrencyCode = mainCurrencyCode
        }
    }
}

extension Expense {
    /// Latest day first and, within a day, the most recently added first.
    static var newestFirst: [SortDescriptor<Expense>] {
        [SortDescriptor(\.dayNumber, order: .reverse), SortDescriptor(\.createdAt, order: .reverse)]
    }

    /// Nil if the saved currency is unknown. Show that as a problem; don't guess an amount.
    var amount: Money? {
        Currency(code: currencyCode).map { Money(minorUnits: amountMinor, currency: $0) }
    }

    /// Nil if the saved number is not a real day.
    var day: LocalDay? { LocalDay(number: dayNumber) }

    var category: ExpenseCategory { ExpenseCategory(rawValue: categoryName) ?? .other }
}

/// The saved values of a deleted expense, for Undo.
///
/// It copies the raw values instead of an `ExpenseDraft`, so that even an unreadable amount or day comes back.
struct DeletedExpense: Identifiable, Equatable {
    let id: UUID
    let createdAt: Date
    let note: String
    let dayNumber: Int
    let categoryName: String
    let amountMinor: Int
    let currencyCode: String
    let mainAmountMinor: Int
}

extension DeletedExpense {
    init(_ expense: Expense) {
        self.init(
            id: expense.id,
            createdAt: expense.createdAt,
            note: expense.note,
            dayNumber: expense.dayNumber,
            categoryName: expense.categoryName,
            amountMinor: expense.amountMinor,
            currencyCode: expense.currencyCode,
            mainAmountMinor: expense.mainAmountMinor
        )
    }
}

enum ExpenseMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
