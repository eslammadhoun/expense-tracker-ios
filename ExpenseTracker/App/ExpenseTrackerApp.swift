import SwiftData
import SwiftUI

@main
struct ExpenseTrackerApp: App {
    private let database = Result { try openDatabase() }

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

    private static func openDatabase() throws -> ModelContainer {
        #if DEBUG
            // UI tests use their own temporary database, so that they start empty and never touch real data.
            let environment = ProcessInfo.processInfo.environment
            if let name = environment["UI_TEST_DATABASE"] {
                let container = try Database.open(in: URL.temporaryDirectory.appending(path: name))
                if environment["UI_TEST_SAMPLE_DATA"] != nil { try SampleData.add(to: container.mainContext) }
                if let count = environment["UI_TEST_EXPENSE_COUNT"].flatMap(Int.init) {
                    try SampleData.add(count: count, to: container.mainContext)
                }
                if let failure = environment["UI_TEST_FAILURE"] { try SampleData.breakDatabase(container, failure) }
                return container
            }
        #endif
        return try Database.open()
    }
}
