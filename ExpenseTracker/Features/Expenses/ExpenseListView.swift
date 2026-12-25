import OSLog
import SwiftData
import SwiftUI

struct ExpenseListView: View {
    let store: ExpenseStore
    let changeCurrency: (Currency) throws -> Void

    @Query(sort: Expense.newestFirst, animation: .default) private var expenses: [Expense]
    @State private var today = LocalDay.today()
    @State private var sheet: Sheet?
    @State private var deletion = UndoableDelete()
    @Environment(\.accessibilityVoiceOverEnabled) private var isVoiceOverOn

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
        let readError = readError

        NavigationStack {
            List {
                ForEach(ExpenseDay.groups(of: readError == nil ? expenses : [])) { day in
                    Section(day.title(today: today)) {
                        ForEach(day.expenses) { expense in
                            Button {
                                sheet = .edit(expense)
                            } label: {
                                ExpenseRow(expense: expense).contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                            .accessibilityHint("Edits this expense")
                            .swipeActions {
                                // Red but without the destructive role, which removes the row before we know
                                // whether deleting worked.
                                Button("Delete", systemImage: "trash") { deletion.delete(expense, from: store) }.tint(
                                    .red)
                            }
                        }
                    }
                }
            }
            .overlay {
                // Only the content changes, so that an open form keeps what was typed when reading fails.
                if let readError {
                    DatabaseErrorView().onAppear { Logger.database.failure("Reading expenses", readError) }
                } else if expenses.isEmpty {
                    emptyState
                }
            }
            .safeAreaInset(edge: .bottom) {
                if deletion.canUndo {
                    UndoBar(undo: { deletion.undo(in: store) }, dismiss: deletion.forget)
                }
            }
            .animation(.default, value: deletion.deleted?.id)
            .navigationTitle("Expenses")
            .toolbar {
                if readError == nil {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Add Expense", systemImage: "plus") { sheet = .add }
                    }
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
                    deletion.forget()
                    self.sheet = nil
                }
            }
        }
        .alert(
            deletion.failure == .undo ? "Couldn’t Bring It Back" : "Couldn’t Delete This Expense",
            isPresented: $deletion.isShowingFailure
        ) {
        } message: {
            Text(deletion.failure == .undo ? "Tap Undo to try again." : "Nothing was changed. Please try again.")
        }
        .task(id: deletion.countdown(isVoiceOverOn: isVoiceOverOn)) {
            await deletion.expire(deletion.countdown(isVoiceOverOn: isVoiceOverOn))
        }
        .onChange(of: deletion.deleted?.id) { _, id in
            guard id != nil else { return }
            AccessibilityNotification.Announcement(String(localized: "Expense deleted. You can undo this.")).post()
        }
        // iOS sends this at midnight and when the time zone changes, or when the app returns after either.
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification)) { _ in
            today = .today()
        }
    }

    /// Without this check, a failed read would look like an empty list.
    private var readError: (any Error)? {
        // `@Query` fills in `fetchError` only when its value is read.
        _ = expenses
        return _expenses.fetchError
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
