import Foundation
import SwiftData

enum RigLogSchema {
    static func makeContainer() -> ModelContainer {
        let schema = Schema([
            Vehicle.self,
            MaintenanceRecord.self,
            MaintenanceReminder.self,
            RigDocument.self,
            TripChecklist.self,
            ChecklistItem.self
        ])
        let stored = ModelConfiguration("RigLogStore", schema: schema, isStoredInMemoryOnly: false)
        do {
            return try ModelContainer(for: schema, configurations: [stored])
        } catch {
            let memory = ModelConfiguration("RigLogMemory", schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [memory])
            } catch {
                fatalError("RigLog could not create a SwiftData container: \(error)")
            }
        }
    }
}

enum RigLogPersistence {
    @MainActor
    static func save(_ context: ModelContext) {
        do {
            try context.save()
        } catch {
            assertionFailure("SwiftData save failed: \(error)")
        }
        WidgetSnapshotWriter.refresh(context: context)
    }
}
