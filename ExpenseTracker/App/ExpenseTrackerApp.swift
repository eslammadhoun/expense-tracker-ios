import SwiftData
import SwiftUI

@main
struct ExpenseTrackerApp: App {
    private let database = Result { try Database.open() }

    var body: some Scene {
        WindowGroup {
            switch database {
            case .success(let container):
                ExpenseListView().modelContainer(container)
            case .failure:
                DatabaseErrorView()
            }
        }
    }
}
