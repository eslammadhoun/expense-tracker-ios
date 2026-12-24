import SwiftData
import SwiftUI

/// Decides which screen the app starts with.
struct RootView: View {
    @State private var currencyStore: MainCurrencyStore

    init(context: ModelContext) {
        _currencyStore = State(initialValue: MainCurrencyStore(context: context))
    }

    var body: some View {
        switch currencyStore.state {
        case .notChosen:
            CurrencyPickerView { try currencyStore.choose($0) }
        case .chosen(let currency):
            ExpenseListView(mainCurrency: currency) { try currencyStore.choose($0) }
        case .unreadable:
            DatabaseErrorView()
        }
    }
}
