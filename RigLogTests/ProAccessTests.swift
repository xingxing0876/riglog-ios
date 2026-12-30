import XCTest
@testable import RigLog

final class ProAccessTests: XCTestCase {
    func testFreeVehicleLimit() {
        XCTAssertTrue(ProAccess.canAddVehicle(currentCount: 0, isPro: false))
        XCTAssertFalse(ProAccess.canAddVehicle(currentCount: 1, isPro: false))
        XCTAssertTrue(ProAccess.canAddVehicle(currentCount: 4, isPro: true))
        XCTAssertTrue(ProAccess.requiresPaywallToAddVehicle(currentCount: 1, isPro: false))
        XCTAssertFalse(ProAccess.requiresPaywallToAddVehicle(currentCount: 0, isPro: false))
    }

    func testFreeDocumentLimitAllowsThreeDocuments() {
        XCTAssertEqual(ProAccess.freeDocumentLimit, 3)
        XCTAssertTrue(ProAccess.canAddDocument(currentCount: 0, isPro: false))
        XCTAssertTrue(ProAccess.canAddDocument(currentCount: 1, isPro: false))
        XCTAssertTrue(ProAccess.canAddDocument(currentCount: 2, isPro: false))
        XCTAssertFalse(ProAccess.canAddDocument(currentCount: 3, isPro: false))
        XCTAssertFalse(ProAccess.canAddDocument(currentCount: 4, isPro: false))
    }

    func testFourthDocumentRequiresPaywallForFreeUsers() {
        XCTAssertFalse(ProAccess.requiresPaywallToAddDocument(currentCount: 2, isPro: false))
        XCTAssertTrue(ProAccess.requiresPaywallToAddDocument(currentCount: 3, isPro: false))
        XCTAssertTrue(ProAccess.requiresPaywallToAddDocument(currentCount: 8, isPro: false))
    }

    func testProUsersCanAddDocumentsBeyondFreeLimit() {
        XCTAssertTrue(ProAccess.canAddDocument(currentCount: 3, isPro: true))
        XCTAssertTrue(ProAccess.canAddDocument(currentCount: 25, isPro: true))
        XCTAssertFalse(ProAccess.requiresPaywallToAddDocument(currentCount: 3, isPro: true))
        XCTAssertFalse(ProAccess.requiresPaywallToAddDocument(currentCount: 25, isPro: true))
    }

    func testSampleVehiclesAndDocumentsAreExcludedFromFreeLimits() {
        let sample = Vehicle(name: SampleVehicleIdentity.name, vin: SampleVehicleIdentity.vin, isSample: true)
        let legacy = Vehicle(name: SampleVehicleIdentity.name, vin: SampleVehicleIdentity.vin)
        let real = Vehicle(name: "Road Home")
        let sampleDocument = RigDocument(title: "Sample Policy", vehicle: sample)
        let realDocuments = (0..<3).map { RigDocument(title: "Doc \($0)", vehicle: real) }

        XCTAssertEqual(ProAccess.billableVehicleCount([sample, legacy]), 0)
        XCTAssertTrue(ProAccess.canAddVehicle(currentCount: ProAccess.billableVehicleCount([sample]), isPro: false))
        XCTAssertFalse(ProAccess.requiresPaywallToAddVehicle(currentCount: ProAccess.billableVehicleCount([sample]), isPro: false))

        XCTAssertEqual(ProAccess.billableDocumentCount([sampleDocument] + realDocuments), 3)
        XCTAssertTrue(ProAccess.canAddDocument(currentCount: ProAccess.billableDocumentCount([sampleDocument]), isPro: false))
        XCTAssertFalse(ProAccess.requiresPaywallToAddDocument(currentCount: ProAccess.billableDocumentCount([sampleDocument]), isPro: false))
        XCTAssertTrue(ProAccess.requiresPaywallToAddDocument(currentCount: ProAccess.billableDocumentCount(realDocuments), isPro: false))
    }
}
