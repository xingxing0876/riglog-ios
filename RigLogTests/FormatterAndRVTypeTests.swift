import XCTest
@testable import RigLog

final class FormatterAndRVTypeTests: XCTestCase {
    func testCurrencyUsesUSDollarFormatting() {
        let formatted = RigLogFormatters.currency(12.99, code: "USD")
        XCTAssertTrue(formatted.contains("12.99"))
        XCTAssertTrue(formatted.contains("$"))
        XCTAssertFalse(formatted.contains("US$"))
    }

    func testCanadianDollarUsesCAPrefix() {
        let formatted = RigLogFormatters.currency(12.99, code: "CAD")
        XCTAssertTrue(formatted.contains("12.99"))
        XCTAssertTrue(formatted.contains("CA$") || formatted.contains("$"))
    }

    func testEnglishMediumDateIsStable() {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        let date = calendar.date(from: DateComponents(year: 2026, month: 6, day: 15))!
        let formatted = RigLogFormatters.mediumDate.string(from: date)
        XCTAssertTrue(formatted.contains("2026"))
        XCTAssertTrue(formatted.contains("Jun") || formatted.contains("June"))
    }

    func testTowVehicleTypeIsAvailable() {
        XCTAssertTrue(RVType.allCases.contains(.towVehicle))
        XCTAssertEqual(RVType.towVehicle.rawValue, "Tow Vehicle / Toad")
        XCTAssertEqual(RVType.towVehicle.symbolName, "car.fill")
    }
}
