import Foundation
import SwiftData

enum Database {
    static var defaultFolder: URL { URL.applicationSupportDirectory.appending(path: "Database") }

    /// Opens the database, creating it on first launch.
    ///
    /// Throws if it cannot be opened. Callers must not delete the files and start again: that is the user's data.
    static func open(in folder: URL = defaultFolder) throws -> ModelContainer {
        // Files created in the folder inherit its protection, including the extra ones SQLite adds.
        let protection: [FileAttributeKey: Any] = [.protectionKey: FileProtectionType.complete]
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try FileManager.default.setAttributes(protection, ofItemAtPath: folder.path(percentEncoded: false))
        return try open(ModelConfiguration(url: folder.appending(path: "expenses.store"), cloudKitDatabase: .none))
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
