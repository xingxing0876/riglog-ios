import SwiftData
import XCTest
@testable import RigLog

@MainActor
final class SampleDataLoaderTests: XCTestCase {
    func testLoadMarksSampleAndDoesNotCreateDuplicates() throws {
        let context = try makeContext()

        try SampleDataLoader.loadSampleRV(into: context)
        try SampleDataLoader.loadSampleRV(into: context)

        let vehicles = try context.fetch(FetchDescriptor<Vehicle>())
        XCTAssertEqual(vehicles.count, 1)
        XCTAssertTrue(vehicles[0].isSample)
        XCTAssertTrue(SampleDataLoader.isSampleVehicle(vehicles[0]))
        XCTAssertEqual(vehicles[0].vin, SampleDataLoader.sampleVIN)
        XCTAssertEqual(vehicles[0].name, SampleDataLoader.sampleName)
    }

    func testLegacySampleSignatureIsRecognized() {
        let legacy = Vehicle(name: SampleDataLoader.sampleName, vin: SampleDataLoader.sampleVIN)
        XCTAssertFalse(legacy.isSample)
        XCTAssertTrue(SampleDataLoader.isSampleVehicle(legacy))

        let renamed = Vehicle(name: "My Van", vin: SampleDataLoader.sampleVIN)
        XCTAssertFalse(SampleDataLoader.isSampleVehicle(renamed))
    }

    func testRemoveSampleVehiclesPreservesUserVehiclesAndChecklists() throws {
        let context = try makeContext()
        let userVehicle = Vehicle(name: "Road Home", make: "Airstream", model: "Interstate")
        context.insert(userVehicle)
        let checklist = TripChecklist(title: "Owner Checklist")
        context.insert(checklist)
        try context.save()

        try SampleDataLoader.loadSampleRV(into: context)
        let loaded = try context.fetch(FetchDescriptor<Vehicle>())
        XCTAssertEqual(loaded.count, 2)

        SampleDataLoader.removeSampleVehicles(from: loaded, context: context)

        let remainingVehicles = try context.fetch(FetchDescriptor<Vehicle>())
        XCTAssertEqual(remainingVehicles.count, 1)
        XCTAssertEqual(remainingVehicles[0].name, "Road Home")
        XCTAssertFalse(remainingVehicles[0].isSampleVehicle)

        let remainingRecords = try context.fetch(FetchDescriptor<MaintenanceRecord>())
        let remainingReminders = try context.fetch(FetchDescriptor<MaintenanceReminder>())
        let remainingDocuments = try context.fetch(FetchDescriptor<RigDocument>())
        XCTAssertTrue(remainingRecords.isEmpty)
        XCTAssertTrue(remainingReminders.isEmpty)
        XCTAssertTrue(remainingDocuments.isEmpty)

        let checklists = try context.fetch(FetchDescriptor<TripChecklist>())
        XCTAssertTrue(checklists.contains { $0.title == "Owner Checklist" })
    }

    func testFreeUserWithSampleCanAddFirstRealRVAndThreeDocuments() throws {
        let context = try makeContext()
        try SampleDataLoader.loadSampleRV(into: context)

        let vehicles = try context.fetch(FetchDescriptor<Vehicle>())
        let documents = try context.fetch(FetchDescriptor<RigDocument>())

        XCTAssertEqual(vehicles.count, 1)
        XCTAssertEqual(documents.count, 3)
        XCTAssertEqual(ProAccess.billableVehicleCount(vehicles), 0)
        XCTAssertEqual(ProAccess.billableDocumentCount(documents), 0)
        XCTAssertFalse(ProAccess.requiresPaywallToAddVehicle(currentCount: ProAccess.billableVehicleCount(vehicles), isPro: false))
        XCTAssertFalse(ProAccess.requiresPaywallToAddDocument(currentCount: ProAccess.billableDocumentCount(documents), isPro: false))

        let real = Vehicle(name: "Road Home")
        context.insert(real)
        for index in 0..<3 {
            context.insert(RigDocument(title: "Real Doc \(index)", vehicle: real))
        }
        try context.save()

        let updatedVehicles = try context.fetch(FetchDescriptor<Vehicle>())
        let updatedDocuments = try context.fetch(FetchDescriptor<RigDocument>())
        XCTAssertEqual(ProAccess.billableVehicleCount(updatedVehicles), 1)
        XCTAssertTrue(ProAccess.requiresPaywallToAddVehicle(currentCount: ProAccess.billableVehicleCount(updatedVehicles), isPro: false))
        XCTAssertEqual(ProAccess.billableDocumentCount(updatedDocuments), 3)
        XCTAssertTrue(ProAccess.requiresPaywallToAddDocument(currentCount: ProAccess.billableDocumentCount(updatedDocuments), isPro: false))
    }

    private func makeContext() throws -> ModelContext {
        let container = try RigLogSchema.makeInMemoryContainer()
        return ModelContext(container)
    }
}
