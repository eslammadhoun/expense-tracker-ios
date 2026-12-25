import Foundation
import OSLog

nonisolated extension Logger {
    static let database = Logger(subsystem: "ExpenseTracker", category: "Database")

    /// The kind of error is readable in logs from a user's phone. Its details are hidden, because they could contain
    /// what the user typed.
    func failure(_ action: String, _ error: any Error) {
        let kind = error as NSError
        self.error(
            "\(action, privacy: .public) failed: \(kind.domain, privacy: .public) \(kind.code, privacy: .public) \(error, privacy: .private)"
        )
    }
}
