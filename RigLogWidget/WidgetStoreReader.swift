import Foundation
import SwiftData

enum WidgetStoreReader {
    static func loadSnapshot() -> WidgetSnapshot {
        guard let container = RigLogSchema.makeLocalOnlyContainerIfPossible() else {
            return WidgetSnapshotStore.load()
        }
        let context = ModelContext(container)
        do {
            let vehicles = try context.fetch(FetchDescriptor<Vehicle>(sortBy: [SortDescriptor(\.createdAt)]))
            return WidgetSnapshotWriter.makeSnapshot(vehicles: vehicles)
        } catch {
            return WidgetSnapshotStore.load()
        }
    }
}
