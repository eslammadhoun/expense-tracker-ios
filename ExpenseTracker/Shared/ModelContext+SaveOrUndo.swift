import OSLog
import SwiftData

extension ModelContext {
    /// Saves all changes, or undoes them all and throws.
    ///
    /// - Parameter restore: Puts back the old values of edited objects. On iOS 18, `rollback` leaves edited values
    ///   in memory, so screens would show something that isn't saved.
    func saveOrUndo(using save: (ModelContext) throws -> Void, alsoUndo restore: () -> Void) throws {
        do {
            try save(self)
        } catch {
            restore()
            rollback()
            Logger.database.failure("Saving", error)
            throw error
        }
    }
}
