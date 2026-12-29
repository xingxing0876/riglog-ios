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
}
