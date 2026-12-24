import SwiftData
import SwiftUI

@main
struct ExpenseTrackerApp: App {
    private let database = Result { try Database.open(in: databaseFolder) }

    var body: some Scene {
        WindowGroup {
            switch database {
            case .success(let container):
                RootView(context: container.mainContext).modelContainer(container)
            case .failure:
                DatabaseErrorView()
            }
        }
    }

    private static var databaseFolder: URL {
        #if DEBUG
            // UI tests use their own temporary database, so that they start empty and never touch real data.
            if let name = ProcessInfo.processInfo.environment["UI_TEST_DATABASE"] {
                return URL.temporaryDirectory.appending(path: name)
            }
        #endif
        return Database.defaultFolder
    }
}
