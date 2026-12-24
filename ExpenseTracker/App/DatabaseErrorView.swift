import SwiftUI

struct DatabaseErrorView: View {
    var body: some View {
        ContentUnavailableView(
            "Can’t Open Your Expenses",
            systemImage: "exclamationmark.triangle",
            description: Text(
                "Your data has not been deleted. Close the app and open it again. If this keeps happening, restart your iPhone."
            )
        )
    }
}

#Preview {
    DatabaseErrorView()
}
