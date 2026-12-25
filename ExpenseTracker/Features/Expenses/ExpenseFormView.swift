import SwiftUI

/// Adds an expense, or edits one.
struct ExpenseFormView: View {
    private let isEditing: Bool
    private let save: (ExpenseDraft) throws -> Void

    @State private var form: ExpenseForm
    @State private var isSaved = false
    @State private var isShowingError = false
    @State private var isAskingToDiscard = false
    @FocusState private var isAmountFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(currency: Currency, editing expense: Expense? = nil, save: @escaping (ExpenseDraft) throws -> Void) {
        self.save = save
        isEditing = expense != nil
        let today = LocalDay.today()
        _form = State(
            initialValue: expense.map { ExpenseForm(editing: $0, currency: currency, today: today) }
                ?? ExpenseForm(currency: currency, today: today)
        )
    }

    var body: some View {
        // Read each time, so that a form left open past midnight allows the new day.
        let today = LocalDay.today()

        NavigationStack {
            Form {
                amountSection
                Section {
                    Picker("Category", selection: $form.input.category) {
                        ForEach(ExpenseCategory.allCases, id: \.self) { category in
                            Label(category.name, systemImage: category.symbolName).tag(category)
                        }
                    }
                    DatePicker("Date", selection: date, in: ...latestDate(today: today), displayedComponents: .date)
                        .environment(\.calendar, .gregorianForDisplay)
                } footer: {
                    ProblemText(form.dayProblem(today: today))
                }
                Section {
                    TextField("Note", text: $form.input.note, prompt: Text("Optional"), axis: .vertical)
                        .accessibilityLabel("Note")
                } header: {
                    Text("Note")
                } footer: {
                    ProblemText(form.noteProblem)
                }
            }
            .scrollDismissesKeyboard(.interactively)
            .navigationTitle(isEditing ? "Edit Expense" : "New Expense")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", action: cancel)
                        .confirmationDialog(
                            "Discard your changes?", isPresented: $isAskingToDiscard, titleVisibility: .visible
                        ) {
                            Button("Discard Changes", role: .destructive) { dismiss() }
                        }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save", action: saveAndClose)
                        .disabled(isSaved || form.draft(today: today) == nil)
                        // The reason is on screen, but VoiceOver users would have to search for it.
                        .accessibilityHint(form.saveProblem(today: today) ?? "")
                }
            }
            .alert("Couldn’t Save This Expense", isPresented: $isShowingError) {
            } message: {
                Text("What you typed is still here. Please try again.")
            }
        }
        // A swipe can't ask first: SwiftUI's `dismissalConfirmationDialog` does nothing for sheets on iOS 27.2.
        // So the form stays open, and Cancel asks.
        .interactiveDismissDisabled(form.hasChanges)
        .onAppear { isAmountFocused = !isEditing }
    }

    private var amountSection: some View {
        Section {
            HStack {
                TextField(
                    "Amount",
                    text: $form.input.amount,
                    prompt: Text(Money(minorUnits: 0, currency: form.currency).typed())
                )
                // Without this, VoiceOver reads the prompt instead of the field's name.
                .accessibilityLabel("Amount")
                .keyboardType(form.currency.decimals == 0 ? .numberPad : .decimalPad)
                .focused($isAmountFocused)
                .font(.title2)
                .monospacedDigit()
                Text(form.currency.code).foregroundStyle(.secondary)
            }
        } header: {
            Text("Amount")
        } footer: {
            ProblemText(form.amountProblem())
        }
    }

    /// The picker works with a moment in time, and the form with a day.
    private var date: Binding<Date> {
        Binding {
            form.input.day.noon(in: .current) ?? .now
        } set: {
            form.input.day = LocalDay($0, in: .current)
        }
    }

    private func latestDate(today: LocalDay) -> Date {
        form.latestDay(today: today).noon(in: .current) ?? .now
    }

    private func cancel() {
        if form.hasChanges { isAskingToDiscard = true } else { dismiss() }
    }

    private func saveAndClose() {
        // The form stays on screen for a moment while it closes, so a second tap must not save again.
        guard !isSaved, let draft = form.draft(today: .today()) else { return }
        do {
            try save(draft)
            isSaved = true
            dismiss()
        } catch {
            isShowingError = true
        }
    }
}

extension Calendar {
    /// Days are Gregorian everywhere in the app, even if the phone uses another calendar, such as the Buddhist one.
    fileprivate static var gregorianForDisplay: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.locale = .current  // For the first day of the week.
        return calendar
    }
}

/// Why something can't be saved. Shows nothing when there is no problem.
private struct ProblemText: View {
    let problem: String?

    init(_ problem: String?) {
        self.problem = problem
    }

    var body: some View {
        if let problem { Text(problem).foregroundStyle(.red) }
    }
}

#Preview("Add") {
    ExpenseFormView(currency: Currency.supported[0]) { _ in }
}
