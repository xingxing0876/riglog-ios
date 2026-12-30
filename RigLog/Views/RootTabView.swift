import SwiftData
import SwiftUI

struct RootTabView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.scenePhase) private var scenePhase
    @Query(sort: \Vehicle.createdAt) private var vehicles: [Vehicle]

    var body: some View {
        TabView {
            DashboardView()
                .tabItem { Label("Dashboard", systemImage: "gauge.with.dots.needle.67percent") }

            LogbookView()
                .tabItem { Label("Logbook", systemImage: "book.closed.fill") }

            ChecklistsView()
                .tabItem { Label("Checklists", systemImage: "checklist") }

            GarageView()
                .tabItem { Label("Garage", systemImage: "bus.fill") }

            SettingsView()
                .tabItem { Label("Settings", systemImage: "gearshape.fill") }
        }
        .onAppear {
            ChecklistSeeder.seedIfNeeded(context: modelContext)
            WidgetSnapshotWriter.refresh(vehicles: vehicles)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active {
                WidgetSnapshotWriter.refresh(context: modelContext)
            }
        }
        .onChange(of: vehicles.count) { _, _ in
            WidgetSnapshotWriter.refresh(vehicles: vehicles)
        }
    }
}

#Preview {
    RootTabView()
        .environment(StoreManager())
        .environment(CloudSyncStatusService(usesCloudKit: false))
        .modelContainer(
            for: [
                Vehicle.self,
                MaintenanceRecord.self,
                MaintenanceReminder.self,
                RigDocument.self,
                TripChecklist.self,
                ChecklistItem.self
            ],
            inMemory: true
        )
}
