import SwiftUI

/// Shown after deleting an expense.
struct UndoBar: View {
    let undo: () -> Void
    let dismiss: () -> Void

    var body: some View {
        // At large text sizes the message and buttons don't fit on one line.
        ViewThatFits(in: .horizontal) {
            HStack {
                Text("Expense deleted").fixedSize()
                Spacer()
                buttons
            }
            VStack(alignment: .leading) {
                Text("Expense deleted")
                buttons
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.horizontal)
        .padding(.vertical, 4)
        .background(Color(.secondarySystemGroupedBackground), in: .rect(cornerRadius: 16))
        .shadow(color: .black.opacity(0.15), radius: 8, y: 2)
        .padding(.horizontal)
        .padding(.bottom, 8)
    }

    private var buttons: some View {
        HStack {
            // 44 points is the smallest size Apple recommends for something to tap.
            Button(action: undo) {
                Text("Undo").bold().frame(minWidth: 44, minHeight: 44).contentShape(.rect)
            }
            Button(action: dismiss) {
                Label("Dismiss", systemImage: "xmark")
                    .labelStyle(.iconOnly)
                    .foregroundStyle(.secondary)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(.rect)
            }
        }
        .fixedSize()
        .buttonStyle(.borderless)
    }
}

#Preview {
    UndoBar(undo: {}, dismiss: {})
}
