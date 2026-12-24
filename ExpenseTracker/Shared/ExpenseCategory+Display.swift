import Foundation

extension ExpenseCategory {
    var name: String {
        switch self {
        case .food: String(localized: "Food")
        case .transport: String(localized: "Transport")
        case .home: String(localized: "Home")
        case .bills: String(localized: "Bills")
        case .health: String(localized: "Health")
        case .shopping: String(localized: "Shopping")
        case .fun: String(localized: "Fun")
        case .other: String(localized: "Other")
        }
    }

    /// The name of an SF Symbol, Apple's built-in icon set.
    var symbolName: String {
        switch self {
        case .food: "fork.knife"
        case .transport: "bus"
        case .home: "house"
        case .bills: "doc.text"
        case .health: "cross.case"
        case .shopping: "bag"
        case .fun: "ticket"
        case .other: "square.grid.2x2"
        }
    }
}
