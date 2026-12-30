import SwiftData
import SwiftUI

@main
struct RigLogApp: App {
    @State private var store = StoreManager()
    private let bootstrap: RigLogContainerBootstrap
    @State private var syncStatus: CloudSyncStatusService

    init() {
        let bootstrap = RigLogSchema.makeContainer()
        self.bootstrap = bootstrap
        _syncStatus = State(initialValue: CloudSyncStatusService(usesCloudKit: bootstrap.usesCloudKit))
    }

    var body: some Scene {
        WindowGroup {
            RootTabView()
                .environment(store)
                .environment(syncStatus)
                .tint(RigLogTheme.accent)
                .task {
                    await syncStatus.refresh()
                }
        }
        .modelContainer(bootstrap.container)
    }
}
