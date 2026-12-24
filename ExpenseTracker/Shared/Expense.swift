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

enum ExpenseMigrationPlan: SchemaMigrationPlan {
    static var schemas: [any VersionedSchema.Type] { [SchemaV1.self] }
    static var stages: [MigrationStage] { [] }
}
