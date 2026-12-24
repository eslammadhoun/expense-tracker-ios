import SwiftUI

struct ExpenseRow: View {
    let expense: Expense

    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        // At the largest text sizes there is no room for the amount beside the text, so it goes below.
        let layout =
            textSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading))
            : AnyLayout(HStackLayout(alignment: .firstTextBaseline))

        layout {
            Label {
                VStack(alignment: .leading) {
                    Text(expense.category.name)
                    if !expense.note.isEmpty {
                        Text(expense.note)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                }
            } icon: {
                Image(systemName: expense.category.symbolName)
                    .accessibilityHidden(true)
            }
            if !textSize.isAccessibilitySize { Spacer() }
            Text(expense.amount?.formatted() ?? String(localized: "Unknown amount"))
                .monospacedDigit()
                .layoutPriority(1)
        }
        .accessibilityElement(children: .combine)
    }
}
