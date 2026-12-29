import SwiftData
import SwiftUI

@main
struct RigLogApp: App {
    @State private var store = StoreManager()
    private let container = RigLogSchema.makeContainer()

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(store)
                .tint(RigLogTheme.accent)
        }
        .modelContainer(container)
    }
}
