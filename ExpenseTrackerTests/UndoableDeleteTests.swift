import Foundation
import SwiftData
import Testing

@testable import ExpenseTracker

@MainActor
struct UndoableDeleteTests {
    private struct DiskFull: Error {}

    private final class Wait {
        var action: () -> Void = {}
    }

    private let container: ModelContainer
    private let store: ExpenseStore
    private let brokenStore: ExpenseStore
    private let shekel = Currency.supported[0]

    init() throws {
        container = try Database.inMemory()
        store = ExpenseStore(context: container.mainContext, mainCurrency: shekel)
        brokenStore = ExpenseStore(
            context: container.mainContext, mainCurrency: shekel, save: { _ in throw DiskFull() })
    }

    private func addExpense(_ note: String) throws -> Expense {
        try store.add(ExpenseDraft(amount: Money(minorUnits: 1250, currency: shekel), day: .today(), note: note))
    }

    private func savedNotes() throws -> [String] {
        try ModelContext(container).fetch(FetchDescriptor<Expense>()).map(\.note).sorted()
    }

    @Test func undoingTwiceBringsBackOneExpense() throws {
        let deletion = UndoableDelete()
        deletion.delete(try addExpense("Lunch"), from: store)
        #expect(deletion.canUndo)
        #expect(try savedNotes().isEmpty)

        deletion.undo(in: store)
        deletion.undo(in: store)
        #expect(try savedNotes() == ["Lunch"])
        #expect(!deletion.canUndo)
        #expect(deletion.failure == nil)
    }

    @Test func onlyTheLatestDeleteCanBeUndone() throws {
        let deletion = UndoableDelete()
        deletion.delete(try addExpense("First"), from: store)
        deletion.delete(try addExpense("Second"), from: store)
        deletion.undo(in: store)
        #expect(try savedNotes() == ["Second"])
    }

    // MARK: When saving fails

    @Test func aFailedDeleteShowsAMessageAndKeepsTheExpense() throws {
        let deletion = UndoableDelete()
        deletion.delete(try addExpense("Lunch"), from: brokenStore)
        #expect(deletion.failure == .delete)
        #expect(!deletion.canUndo)
        #expect(try savedNotes() == ["Lunch"])
    }

    /// The earlier expense is still deleted, so it must still be possible to bring it back.
    @Test func aFailedDeleteKeepsTheEarlierUndo() throws {
        let deletion = UndoableDelete()
        deletion.delete(try addExpense("First"), from: store)
        deletion.delete(try addExpense("Second"), from: brokenStore)
        deletion.isShowingFailure = false
        deletion.undo(in: store)
        #expect(try savedNotes() == ["First", "Second"])
    }

    @Test func aFailedUndoShowsAMessageAndCanBeTriedAgain() throws {
        let deletion = UndoableDelete()
        deletion.delete(try addExpense("Lunch"), from: store)
        deletion.undo(in: brokenStore)
        #expect(deletion.failure == .undo)
        #expect(deletion.canUndo)

        deletion.isShowingFailure = false
        #expect(deletion.failure == nil)
        deletion.undo(in: store)
        #expect(try savedNotes() == ["Lunch"])
    }

    // MARK: Time running out

    @Test func undoGoesAwayWhenTheTimeIsUp() async throws {
        let deletion = UndoableDelete(sleep: {})
        deletion.delete(try addExpense("Lunch"), from: store)
        await deletion.expire(deletion.countdown(isVoiceOverOn: false))
        #expect(!deletion.canUndo)
    }

    @Test func theClockStopsForVoiceOverAndMessages() throws {
        let deletion = UndoableDelete()
        #expect(deletion.countdown(isVoiceOverOn: false) == nil)
        deletion.delete(try addExpense("Lunch"), from: store)
        #expect(deletion.countdown(isVoiceOverOn: false) != nil)
        #expect(deletion.countdown(isVoiceOverOn: true) == nil)
        deletion.undo(in: brokenStore)
        #expect(deletion.countdown(isVoiceOverOn: false) == nil)
    }

    @Test func anOldCountdownDoesNotRemoveANewerUndo() async throws {
        let wait = Wait()
        let deletion = UndoableDelete(sleep: { wait.action() })
        deletion.delete(try addExpense("First"), from: store)
        let second = try addExpense("Second")
        wait.action = { deletion.delete(second, from: store) }

        await deletion.expire(deletion.countdown(isVoiceOverOn: false))
        #expect(deletion.canUndo)
        deletion.undo(in: store)
        #expect(try savedNotes() == ["Second"])
    }

    @Test func aCancelledCountdownKeepsUndo() async throws {
        let deletion = UndoableDelete(sleep: { throw CancellationError() })
        deletion.delete(try addExpense("Lunch"), from: store)
        await deletion.expire(deletion.countdown(isVoiceOverOn: false))
        #expect(deletion.canUndo)
    }
}
