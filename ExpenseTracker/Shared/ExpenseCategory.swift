/// The raw values are saved in the database, so never rename them without migrating data.
nonisolated enum ExpenseCategory: String, CaseIterable, Sendable {
    case food, transport, home, bills, health, shopping, fun, other
}
