import SwiftData
import SwiftUI

struct ExpenseListView: View {
    let store: ExpenseStore
    let changeCurrency: (Currency) throws -> Void

    @Query(sort: Expense.newestFirst) private var expenses: [Expense]
    @State private var today = LocalDay.today()
    @State private var sheet: Sheet?

    /// One value, because only one sheet can be open at a time.
    private enum Sheet: Identifiable {
        case add
        case edit(Expense)
        case changeCurrency

        var id: AnyHashable {
            switch self {
            case .add: "add"
            case .edit(let expense): expense.id
            case .changeCurrency: "changeCurrency"
            }
        }
    }

    var body: some View {
        NavigationStack {
            List {
                ForEach(ExpenseDay.groups(of: expenses)) { day in
                    Section(day.title(today: today)) {
                        ForEach(day.expenses) { expense in
                            Button {
                                sheet = .edit(expense)
                            } label: {
                                ExpenseRow(expense: expense).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Edits this expense")
                        }
                    }
                }
            }
            .overlay {
                if expenses.isEmpty { emptyState }
            }
            .navigationTitle("Expenses")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button("Add Expense", systemImage: "plus") { sheet = .add }
                }
            }
        }
        .sheet(item: $sheet) { sheet in
            switch sheet {
            case .add:
                ExpenseFormView(currency: store.mainCurrency) { try store.add($0) }
            case .edit(let expense):
                ExpenseFormView(currency: store.mainCurrency, editing: expense) { try store.update(expense, with: $0) }
            case .changeCurrency:
                CurrencyPickerView(current: store.mainCurrency, cancel: { self.sheet = nil }) { currency in
                    try changeCurrency(currency)
                    self.sheet = nil
                }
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
            Text("Your expenses will appear here, with totals in \(store.mainCurrency.displayName()).")
        } actions: {
            Button("Add Expense") { sheet = .add }
                .buttonStyle(.borderedProminent)
            Button("Change Currency") { sheet = .changeCurrency }
        }
    }
}

// Previews use sample data, which exists only in debug builds.
#if DEBUG
    #Preview("Expenses") {
        if let container = try? SampleData.previewContainer() {
            ExpenseListView(
                store: ExpenseStore(context: container.mainContext, mainCurrency: Currency.supported[0])
            ) { _ in }
            .modelContainer(container)
        }
    }

    #Preview("Empty") {
        if let container = try? Database.inMemory() {
            ExpenseListView(
                store: ExpenseStore(context: container.mainContext, mainCurrency: Currency.supported[0])
            ) { _ in }
            .modelContainer(container)
        }
    }
#endif
