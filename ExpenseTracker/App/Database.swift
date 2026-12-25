import Foundation
import OSLog
import SwiftData

enum Database {
    static var defaultFolder: URL { URL.applicationSupportDirectory.appending(path: "Database") }

    /// Opens the database, creating it on first launch.
    ///
    /// Throws if it cannot be opened. Callers must not delete the files and start again: that is the user's data.
    static func open(in folder: URL = defaultFolder) throws -> ModelContainer {
        do {
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
            try protect(folder)
            let container = try open(
                ModelConfiguration(url: folder.appending(path: "expenses.store"), cloudKitDatabase: .none))
            // SwiftData may give its files weaker protection than their folder has, so set it on each file too,
            // including the extra ones SQLite adds.
            try FileManager.default.contentsOfDirectory(at: folder, includingPropertiesForKeys: nil).forEach(protect)
            return container
        } catch {
            Logger.database.failure("Opening", error)
            throw error
        }
    }

    /// Makes a file or folder unreadable while the phone is locked.
    private static func protect(_ item: URL) throws {
        do {
            try FileManager.default.setAttributes(
                [.protectionKey: FileProtectionType.complete], ofItemAtPath: item.path(percentEncoded: false))
        } catch CocoaError.fileNoSuchFile, CocoaError.fileReadNoSuchFile {
            // SQLite may remove its extra files at any time, and then there is nothing to protect.
        }
    }

    static func inMemory() throws -> ModelContainer {
        try open(ModelConfiguration(isStoredInMemoryOnly: true, cloudKitDatabase: .none))
    }

    private static func open(_ configuration: ModelConfiguration) throws -> ModelContainer {
        let container = try ModelContainer(
            for: Schema(versionedSchema: SchemaV1.self),
            migrationPlan: ExpenseMigrationPlan.self,
            configurations: configuration
        )
        // ExpenseStore saves explicitly, so that it can report and undo a failure.
        container.mainContext.autosaveEnabled = false
        return container
    }
}
