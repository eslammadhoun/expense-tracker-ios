import SwiftData
import SwiftUI

struct ExpenseListView: View {
    let mainCurrency: Currency
    let changeCurrency: (Currency) throws -> Void

    @Query(sort: Expense.newestFirst) private var expenses: [Expense]
    @State private var today = LocalDay.today()
    @State private var isChangingCurrency = false

    var body: some View {
        NavigationStack {
            List {
                ForEach(ExpenseDay.groups(of: expenses)) { day in
                    Section(day.title(today: today)) {
                        ForEach(day.expenses) { ExpenseRow(expense: $0) }
                    }
                }
            }
            .overlay {
                if expenses.isEmpty { emptyState }
            }
            .navigationTitle("Expenses")
        }
        .sheet(isPresented: $isChangingCurrency) {
            CurrencyPickerView(current: mainCurrency, cancel: { isChangingCurrency = false }) { currency in
                try changeCurrency(currency)
                isChangingCurrency = false
            }
        }
        // iOS sends this at midnight and when the time zone changes, or when the app returns after either.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = .today()
        }
    }

    private var emptyState: some View {
        ContentUnavailableView {
            Label("No Expenses Yet", systemImage: "tray")
        } description: {
            Text("Your expenses will appear here, with totals in \(mainCurrency.displayName()).")
        } actions: {
            Button("Change Currency") { isChangingCurrency = true }
        }
    }
}

// Previews use sample data, which exists only in debug builds.
#if DEBUG
    #Preview("Expenses") {
        if let container = try? SampleData.previewContainer() {
            ExpenseListView(mainCurrency: Currency.supported[0]) { _ in }.modelContainer(container)
        }
    }

    #Preview("Empty") {
        if let container = try? Database.inMemory() {
            ExpenseListView(mainCurrency: Currency.supported[0]) { _ in }.modelContainer(container)
        }
    }
#endif
