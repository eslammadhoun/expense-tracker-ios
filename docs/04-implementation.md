# 4. Implementation

Status: **Feature 1 built and reviewed**. Each feature is planned with `/implement-feature` and approved before coding.

## Feature 1: Expenses

- [x] 1. Xcode project with an empty screen, first tests and the GitHub check
- [x] 2. Money, Currency and LocalDay, with tests
- [x] 3. Expense and ExpenseStore, with tests
- [x] 4. First launch: choose main currency
- [x] 5. List and empty state, with a Change currency button until the first expense
- [x] 6. Add and edit form
- [x] 7. Delete with undo, and UI tests

## Later features

Stages are written when each feature is planned.

- [ ] Feature 2: Organise
- [ ] Feature 3: Chart
- [ ] Feature 4: Currency
- [ ] Feature 5: App lock

## Changes from the plan

Record what changed and why.

- Stage 1 has two tests instead of one: a UI test that the app opens, and a unit test that guards the iOS 18 minimum.
- Stage 3: until the Currency feature, `ExpenseStore` refuses amounts that are not in the main currency, because
  totals would be wrong.
- Stage 4: the main currency is saved in the database, not UserDefaults, because every total depends on it.
- Stage 6: swiping down on a form with unsaved changes keeps it open instead of asking; Cancel asks. SwiftUI's
  `dismissalConfirmationDialog` does nothing for sheets on iOS 27.2.
- Stage 7: deleting takes effect at once, and Undo saves a copy again with the same ID and creation time. Hiding the
  expense and deleting it later would bring it back if the app closed in between.
- After the review of Feature 1: an edited expense may keep a saved date that is now in the future. Before, travelling
  west could make an expense impossible to edit.
