import SwiftUI

/// Asks for the main currency on first launch.
struct CurrencyPickerView: View {
    let choose: (Currency) throws -> Void

    // The first supported currency is ILS.
    @State private var selection = Currency.supported[0]
    @State private var isShowingError = false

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
            .safeAreaInset(edge: .bottom) {
                Button(action: save) {
                    Text("Continue").frame(maxWidth: .infinity)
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
