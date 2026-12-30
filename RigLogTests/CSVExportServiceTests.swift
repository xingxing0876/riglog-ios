import XCTest
@testable import RigLog

final class CSVExportServiceTests: XCTestCase {
    func testCarriageReturnFieldsAreQuoted() {
        let vehicle = Vehicle(name: "Wanderer", notes: "Line one\rLine two")
        let csv = CSVExportService.makeBackupCSV(vehicles: [vehicle])
        XCTAssertTrue(csv.contains("\"Line one\rLine two\""))
    }

    func testCommaQuoteAndNewlineFieldsAreQuoted() {
        let vehicle = Vehicle(name: "Coach, \"A\"", notes: "First\nSecond")
        let csv = CSVExportService.makeBackupCSV(vehicles: [vehicle])
        XCTAssertTrue(csv.contains("\"Coach, \"\"A\"\"\""))
        XCTAssertTrue(csv.contains("\"First\nSecond\""))
    }
}
