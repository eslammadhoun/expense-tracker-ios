import SwiftUI

/// Asks for the main currency, on first launch or to correct it before the first expense.
struct CurrencyPickerView: View {
    /// Nil on first launch, when a choice is required.
    let cancel: (() -> Void)?
    let choose: (Currency) throws -> Void

    @State private var selection: Currency
    @State private var isShowingError = false

    /// The first supported currency, ILS, is selected unless there is a current one.
    init(
        current: Currency = Currency.supported[0],
        cancel: (() -> Void)? = nil,
        choose: @escaping (Currency) throws -> Void
    ) {
        self.cancel = cancel
        self.choose = choose
        _selection = State(initialValue: current)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Text("Totals are shown in this currency. You can’t change it after adding your first expense.")
                }
                Picker("Currency", selection: $selection) {
                    ForEach(Currency.supported, id: \.self) { currency in
                        Text(currency.displayName()).tag(currency)
                    }
                }
                .pickerStyle(.inline)
                .labelsHidden()
            }
            .navigationTitle("Currency")
            .toolbar {
                if let cancel {
                    ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: cancel) }
                }
            }
            .safeAreaInset(edge: .bottom) {
                Button(action: save) {
                    Text(cancel == nil ? "Continue" : "Save").frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .padding()
                .background(.bar)
            }
            .alert("Couldn’t Save Your Choice", isPresented: $isShowingError) {
            } message: {
                Text("Please try again.")
            }
        }
    }

    private func save() {
        do {
            try choose(selection)
        } catch {
            isShowingError = true
        }
    }
}

#Preview {
    CurrencyPickerView { _ in }
}
