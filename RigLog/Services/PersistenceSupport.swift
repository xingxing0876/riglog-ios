import Foundation
import SwiftData

struct RigLogContainerBootstrap {
    let container: ModelContainer
    let usesCloudKit: Bool
}

enum RigLogSchema {
    static let modelTypes: [any PersistentModel.Type] = [
        Vehicle.self,
        MaintenanceRecord.self,
        MaintenanceReminder.self,
        RigDocument.self,
        TripChecklist.self,
        ChecklistItem.self
    ]

    static var schema: Schema {
        Schema(modelTypes)
    }

    static func makeContainer() -> RigLogContainerBootstrap {
        migrateStoreToAppGroupIfNeeded()
        let schema = schema

        do {
            let cloud = try makeConfiguration(
                schema: schema,
                cloudKitDatabase: .private(RigLogConstants.iCloudContainerIdentifier)
            )
            let container = try ModelContainer(for: schema, configurations: [cloud])
            return RigLogContainerBootstrap(container: container, usesCloudKit: true)
        } catch {
            return RigLogContainerBootstrap(container: makeLocalOnlyContainer(), usesCloudKit: false)
        }
    }

    static func makeLocalOnlyContainer() -> ModelContainer {
        if let container = makeLocalOnlyContainerIfPossible() {
            return container
        }
        fatalError("RigLog could not create a local SwiftData container")
    }

    static func makeLocalOnlyContainerIfPossible() -> ModelContainer? {
        let schema = schema
        do {
            let local = try makeConfiguration(schema: schema, cloudKitDatabase: .none)
            return try ModelContainer(for: schema, configurations: [local])
        } catch {
            let memory = ModelConfiguration(
                "RigLogMemory",
                schema: schema,
                isStoredInMemoryOnly: true,
                cloudKitDatabase: .none
            )
            return try? ModelContainer(for: schema, configurations: [memory])
        }
    }

    static func makeInMemoryContainer() throws -> ModelContainer {
        let configuration = ModelConfiguration(
            "RigLogTests",
            schema: schema,
            isStoredInMemoryOnly: true,
            cloudKitDatabase: .none
        )
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    static var storeURL: URL {
        if let groupURL = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: AppGroup.identifier) {
            return groupURL.appendingPathComponent(RigLogConstants.storeFileName)
        }
        let support = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
            ?? FileManager.default.temporaryDirectory
        return support.appendingPathComponent(RigLogConstants.storeFileName)
    }

    private static func makeConfiguration(
        schema: Schema,
        cloudKitDatabase: ModelConfiguration.CloudKitDatabase
    ) throws -> ModelConfiguration {
        ModelConfiguration(
            "RigLogStore",
            schema: schema,
            url: storeURL,
            cloudKitDatabase: cloudKitDatabase
        )
    }

    private static func migrateStoreToAppGroupIfNeeded() {
        let destination = storeURL
        let fileManager = FileManager.default
        guard !fileManager.fileExists(atPath: destination.path) else { return }

        let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first
        let candidates = [
            support?.appendingPathComponent("RigLogStore.store"),
            support?.appendingPathComponent("default.store"),
            support?.appendingPathComponent(RigLogConstants.storeFileName)
        ].compactMap { $0 }

        for source in candidates where fileManager.fileExists(atPath: source.path) && source != destination {
            try? fileManager.createDirectory(at: destination.deletingLastPathComponent(), withIntermediateDirectories: true)
            try? fileManager.copyItem(at: source, to: destination)
            for suffix in ["-shm", "-wal"] {
                let sidecar = URL(fileURLWithPath: source.path + suffix)
                if fileManager.fileExists(atPath: sidecar.path) {
                    try? fileManager.copyItem(at: sidecar, to: URL(fileURLWithPath: destination.path + suffix))
                }
            }
            break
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
