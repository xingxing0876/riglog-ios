import SwiftData
import XCTest
@testable import RigLog

final class CloudKitModelCompatibilityTests: XCTestCase {
    func testModelsInitializeWithDefaults() {
        let vehicle = Vehicle()
        XCTAssertFalse(vehicle.id.uuidString.isEmpty)
        XCTAssertEqual(vehicle.name, "")
        XCTAssertEqual(vehicle.recordList.count, 0)
        XCTAssertEqual(vehicle.reminderList.count, 0)
        XCTAssertEqual(vehicle.documentList.count, 0)
        XCTAssertFalse(vehicle.isSample)
        XCTAssertFalse(vehicle.isSampleVehicle)
        XCTAssertNil(vehicle.coverPhotoData)

        let record = MaintenanceRecord()
        XCTAssertEqual(record.title, "")
        XCTAssertEqual(record.currencyCode, "USD")
        XCTAssertNil(record.receiptImageData)
        XCTAssertNil(record.vehicle)

        let reminder = MaintenanceReminder()
        XCTAssertEqual(reminder.title, "")
        XCTAssertTrue(reminder.notificationsEnabled)
        XCTAssertNil(reminder.vehicle)

        let document = RigDocument()
        XCTAssertEqual(document.title, "")
        XCTAssertFalse(document.attachmentIsPDF)
        XCTAssertNil(document.attachmentData)
        XCTAssertNil(document.vehicle)

        let checklist = TripChecklist()
        XCTAssertEqual(checklist.title, "")
        XCTAssertEqual(checklist.itemList.count, 0)

        let item = ChecklistItem()
        XCTAssertEqual(item.title, "")
        XCTAssertFalse(item.isChecked)
        XCTAssertNil(item.checklist)
    }

    @MainActor
    func testRelationshipsPersistAndCascadeInMemory() throws {
        let container = try RigLogSchema.makeInMemoryContainer()
        let context = ModelContext(container)

        let vehicle = Vehicle(name: "Cascade Coach")
        context.insert(vehicle)

        let record = MaintenanceRecord(title: "Oil", vehicle: vehicle)
        let reminder = MaintenanceReminder(title: "Roof", dueDate: Date(), vehicle: vehicle)
        let document = RigDocument(title: "Insurance", vehicle: vehicle)
        context.insert(record)
        context.insert(reminder)
        context.insert(document)

        let checklist = TripChecklist(title: "Pre-Trip")
        context.insert(checklist)
        let item = ChecklistItem(title: "Tires", checklist: checklist)
        context.insert(item)
        try context.save()

        XCTAssertEqual(try context.fetch(FetchDescriptor<Vehicle>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<MaintenanceRecord>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<MaintenanceReminder>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<RigDocument>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<TripChecklist>()).count, 1)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ChecklistItem>()).count, 1)

        context.delete(vehicle)
        context.delete(checklist)
        try context.save()

        XCTAssertEqual(try context.fetch(FetchDescriptor<Vehicle>()).count, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<MaintenanceRecord>()).count, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<MaintenanceReminder>()).count, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<RigDocument>()).count, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<TripChecklist>()).count, 0)
        XCTAssertEqual(try context.fetch(FetchDescriptor<ChecklistItem>()).count, 0)
    }

    func testCloudKitContainerIdentifierIsCentralized() {
        XCTAssertEqual(RigLogConstants.iCloudContainerIdentifier, "iCloud.com.riglog.app")
        XCTAssertEqual(RigLogSchema.storeURL.lastPathComponent, "RigLog.store")
    }

    @MainActor
    func testLocalOnlyContainerCanBeCreated() {
        let container = RigLogSchema.makeLocalOnlyContainer()
        let context = ModelContext(container)
        context.insert(Vehicle(name: "Local Van"))
        XCTAssertNoThrow(try context.save())
    }

    @MainActor
    func testVehicleCoverPhotoDefaultsToNilAndPersists() throws {
        let container = try RigLogSchema.makeInMemoryContainer()
        let context = ModelContext(container)

        let vehicle = Vehicle(name: "Cover Coach")
        XCTAssertNil(vehicle.coverPhotoData)
        context.insert(vehicle)
        try context.save()

        let stored = try XCTUnwrap(try context.fetch(FetchDescriptor<Vehicle>()).first)
        XCTAssertNil(stored.coverPhotoData)

        let photo = Data([0xFF, 0xD8, 0xFF, 0xD9])
        stored.coverPhotoData = photo
        try context.save()

        let updated = try XCTUnwrap(try context.fetch(FetchDescriptor<Vehicle>()).first)
        XCTAssertEqual(updated.coverPhotoData, photo)
    }
}
