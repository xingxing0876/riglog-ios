import XCTest
@testable import RigLog

final class ChecklistCalculatorTests: XCTestCase {
    func testEmptyChecklistProgress() {
        let progress = ChecklistCalculator.progress(isChecked: [])
        XCTAssertEqual(progress.completed, 0)
        XCTAssertEqual(progress.total, 0)
        XCTAssertEqual(progress.fraction, 0)
        XCTAssertEqual(progress.label, "0 / 0 completed")
        XCTAssertFalse(progress.isComplete)
    }

    func testPartialProgressCountsCheckedItems() {
        let progress = ChecklistCalculator.progress(isChecked: [true, false, true, false, false])
        XCTAssertEqual(progress.completed, 2)
        XCTAssertEqual(progress.total, 5)
        XCTAssertEqual(progress.fraction, 0.4, accuracy: 0.0001)
        XCTAssertEqual(progress.label, "2 / 5 completed")
        XCTAssertFalse(progress.isComplete)
    }

    func testCompleteProgress() {
        let progress = ChecklistCalculator.progress(isChecked: [true, true, true])
        XCTAssertEqual(progress.completed, 3)
        XCTAssertEqual(progress.total, 3)
        XCTAssertEqual(progress.fraction, 1)
        XCTAssertTrue(progress.isComplete)
        XCTAssertEqual(progress.label, "3 / 3 completed")
    }

    func testResetUnchecksEveryItem() {
        var flags = [true, false, true, true]
        ChecklistCalculator.reset(&flags)
        XCTAssertEqual(flags, [false, false, false, false])
        let progress = ChecklistCalculator.progress(isChecked: flags)
        XCTAssertEqual(progress.completed, 0)
        XCTAssertEqual(progress.total, 4)
        XCTAssertEqual(progress.label, "0 / 4 completed")
    }

    func testStarterTemplatesContainPracticalRVItems() {
        XCTAssertEqual(ChecklistSeeder.templates.count, 4)
        XCTAssertEqual(ChecklistSeeder.templates.map(\.title), [
            "Pre-Trip Safety",
            "Camp Setup",
            "Departure & Pack-Up",
            "Winterization"
        ])
        XCTAssertTrue(ChecklistSeeder.templates[0].items.contains("Tire pressure & lug torque"))
        XCTAssertTrue(ChecklistSeeder.templates[1].items.contains("Check slideout clearance before extending"))
        XCTAssertTrue(ChecklistSeeder.templates[2].items.contains("Dump black then grey tank & rinse"))
        XCTAssertTrue(ChecklistSeeder.templates[3].items.contains("Pour antifreeze in P-traps"))
    }

    func testRoadsidePhoneDetection() {
        XCTAssertTrue(PhoneNumberDetector.looksLikePhoneNumber("1-800-555-0148"))
        XCTAssertTrue(PhoneNumberDetector.looksLikePhoneNumber("+1 (800) 555-0148"))
        XCTAssertFalse(PhoneNumberDetector.looksLikePhoneNumber("POL-RV-2048-9912"))
        XCTAssertFalse(PhoneNumberDetector.looksLikePhoneNumber("RM8505"))
        XCTAssertEqual(PhoneNumberDetector.telURL(from: "1-800-555-0148")?.absoluteString, "tel:18005550148")
    }
}
