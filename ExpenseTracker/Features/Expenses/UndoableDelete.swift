import Foundation
import Observation

/// Deletes an expense and, for a while, can bring the latest one back.
@MainActor
@Observable
final class UndoableDelete {
    enum Failure {
        case delete, undo
    }

    private(set) var failure: Failure?
    private(set) var deleted: DeletedExpense?

    @ObservationIgnored private let sleep: @MainActor () async throws -> Void

    /// `sleep` exists so that tests don't wait for real time.
    init(sleep: @escaping @MainActor () async throws -> Void = { try await Task.sleep(for: .seconds(10)) }) {
        self.sleep = sleep
    }

    // Looks unnecessary, but without it the app can crash on iOS 18, where a Swift bug affects the automatic one.
    // `DeinitTests` checks this.
    nonisolated deinit {}

    var canUndo: Bool { deleted != nil }

    /// For the alert, which sets this to false when it closes.
    var isShowingFailure: Bool {
        get { failure != nil }
        set { if !newValue { failure = nil } }
    }

    func delete(_ expense: Expense, from store: ExpenseStore) {
        do {
            deleted = try store.delete(expense)
        } catch {
            failure = .delete
        }
    }

    /// Does nothing if there is nothing to bring back, such as on the second tap of a double tap.
    func undo(in store: ExpenseStore) {
        guard let deleted else { return }
        do {
            try store.restore(deleted)
            self.deleted = nil
        } catch {
            // The copy stays, so that the user can try again.
            failure = .undo
        }
    }

    func forget() {
        deleted = nil
    }

    /// The expense whose time is running, or nil while the clock is stopped. A new value starts the time again.
    ///
    /// It stops while a message is on screen, and with VoiceOver, because listening takes longer than looking.
    func countdown(isVoiceOverOn: Bool) -> UUID? {
        isVoiceOverOn || failure != nil ? nil : deleted?.id
    }

    /// Waits, then forgets the expense. Cancelling the task keeps it.
    func expire(_ id: UUID?) async {
        guard let id else { return }
        do { try await sleep() } catch { return }
        // Another expense may have been deleted during the wait, and it has its own time.
        guard !Task.isCancelled, deleted?.id == id else { return }
        deleted = nil
    }
}
