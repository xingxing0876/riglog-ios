import XCTest
@testable import RigLog

final class InputValidatorTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: 15))!
    }

    func testOdometerAcceptsBoundariesAndStripsCommas() {
        XCTAssertTrue(InputValidator.validateOdometer("0").isValid)
        XCTAssertTrue(InputValidator.validateOdometer("2,000,000").isValid)
        XCTAssertEqual(InputValidator.parseOdometer(" 42,850 "), 42850)
        XCTAssertEqual(InputValidator.sanitizeOdometerInput("42,850 mi"), "42850")
    }

    func testOdometerRejectsNegativeAndOutOfRangeValues() {
        XCTAssertFalse(InputValidator.validateOdometer("-1").isValid)
        XCTAssertFalse(InputValidator.validateOdometer("2000001").isValid)
        XCTAssertFalse(InputValidator.validateOdometer("").isValid)
        XCTAssertFalse(InputValidator.validateOdometerValue(-5).isValid)
    }

    func testGeneratorHoursAcceptsOneDecimalAndBoundaries() {
        XCTAssertTrue(InputValidator.validateGeneratorHours("0").isValid)
        XCTAssertTrue(InputValidator.validateGeneratorHours("312.5").isValid)
        XCTAssertTrue(InputValidator.validateGeneratorHours("50,000").isValid)
        XCTAssertTrue(InputValidator.validateGeneratorHours("1,234.0").isValid)
    }

    func testGeneratorHoursRejectsNegativeExtraDecimalsAndOverflow() {
        XCTAssertFalse(InputValidator.validateGeneratorHours("-0.1").isValid)
        XCTAssertFalse(InputValidator.validateGeneratorHours("12.34").isValid)
        XCTAssertFalse(InputValidator.validateGeneratorHours("50000.1").isValid)
    }

    func testCostAllowsZeroCommasAndCurrencySymbols() {
        XCTAssertTrue(InputValidator.validateCost("").isValid)
        XCTAssertTrue(InputValidator.validateCost("0").isValid)
        XCTAssertTrue(InputValidator.validateCost("$1,234.56").isValid)
        XCTAssertEqual(InputValidator.parsedCost("€ 80.5"), 80.5, accuracy: 0.001)
        XCTAssertTrue(InputValidator.validateCost("1000000").isValid)
    }

    func testCostRejectsNegativeExtraDecimalsAndOverflow() {
        XCTAssertFalse(InputValidator.validateCost("-1").isValid)
        XCTAssertFalse(InputValidator.validateCost("12.345").isValid)
        XCTAssertFalse(InputValidator.validateCost("1000000.01").isValid)
    }

    func testVINNormalizationUppercasesAndStripsSeparators() {
        XCTAssertEqual(InputValidator.normalizeVIN("1fdwe35s98da12345"), "1FDWE35S98DA12345")
        XCTAssertEqual(InputValidator.normalizeVIN("1FDW-E35S 98DA-12345"), "1FDWE35S98DA12345")
        XCTAssertEqual(InputValidator.normalizeVIN("abc!@#123"), "ABC123")
        XCTAssertTrue(InputValidator.validateVIN("").isValid)
        XCTAssertEqual(InputValidator.vinHint(for: "SHORTVIN"), InputValidator.vinSoftHint)
        XCTAssertNil(InputValidator.vinHint(for: "1FDWE35S98DA12345"))
        XCTAssertNil(InputValidator.vinHint(for: ""))
    }

    func testYearRangeIncludesCurrentYearPlusTwo() {
        let current = InputValidator.currentYear(calendar: calendar, now: now)
        XCTAssertEqual(current, 2026)
        XCTAssertTrue(InputValidator.validateYear(1950, calendar: calendar, now: now).isValid)
        XCTAssertTrue(InputValidator.validateYear(current + 2, calendar: calendar, now: now).isValid)
        XCTAssertFalse(InputValidator.validateYear(1949, calendar: calendar, now: now).isValid)
        XCTAssertFalse(InputValidator.validateYear(current + 3, calendar: calendar, now: now).isValid)
        XCTAssertEqual(InputValidator.maxYear(calendar: calendar, now: now), 2028)
    }

    func testRepeatIntervalLimits() {
        XCTAssertTrue(InputValidator.validateRepeatMonths("").isValid)
        XCTAssertTrue(InputValidator.validateRepeatMonths("1").isValid)
        XCTAssertTrue(InputValidator.validateRepeatMonths("120").isValid)
        XCTAssertFalse(InputValidator.validateRepeatMonths("0").isValid)
        XCTAssertFalse(InputValidator.validateRepeatMonths("121").isValid)

        XCTAssertTrue(InputValidator.validateRepeatMileage("").isValid)
        XCTAssertTrue(InputValidator.validateRepeatMileage("100").isValid)
        XCTAssertTrue(InputValidator.validateRepeatMileage("500,000").isValid)
        XCTAssertFalse(InputValidator.validateRepeatMileage("99").isValid)
        XCTAssertFalse(InputValidator.validateRepeatMileage("500001").isValid)
    }

    func testDueScheduleRequiresDateOrMileage() {
        XCTAssertFalse(InputValidator.validateDueSchedule(hasDueDate: false, hasDueOdometer: false, dueOdometerText: "").isValid)
        XCTAssertTrue(InputValidator.validateDueSchedule(hasDueDate: true, hasDueOdometer: false, dueOdometerText: "").isValid)
        XCTAssertTrue(InputValidator.validateDueSchedule(hasDueDate: false, hasDueOdometer: true, dueOdometerText: "45000").isValid)
        XCTAssertFalse(InputValidator.validateDueSchedule(hasDueDate: false, hasDueOdometer: true, dueOdometerText: "2000001").isValid)
    }

    func testPDFSizeLimit() {
        XCTAssertEqual(InputValidator.maxPDFBytes, 20 * 1024 * 1024)
        XCTAssertTrue(InputValidator.isPDFWithinLimit(20 * 1024 * 1024))
        XCTAssertTrue(InputValidator.validatePDFSize(1_024).isValid)
        XCTAssertFalse(InputValidator.isPDFWithinLimit(20 * 1024 * 1024 + 1))
        XCTAssertEqual(InputValidator.validatePDFSize(20 * 1024 * 1024 + 1).message, InputValidator.pdfTooLargeMessage)
    }

    func testRequiredTitlesAndNotesLimits() {
        XCTAssertFalse(InputValidator.validateRequiredTitle("   ", maxLength: 60, fieldName: "Name").isValid)
        XCTAssertTrue(InputValidator.validateRequiredTitle("Wanderer", maxLength: 60, fieldName: "Name").isValid)
        XCTAssertFalse(InputValidator.validateRequiredTitle(String(repeating: "A", count: 61), maxLength: 60, fieldName: "Name").isValid)
        XCTAssertTrue(InputValidator.validateNotes(String(repeating: "n", count: 2_000)).isValid)
        XCTAssertFalse(InputValidator.validateNotes(String(repeating: "n", count: 2_001)).isValid)
        XCTAssertTrue(InputValidator.validateReferenceNumber("1-800-555-0148").isValid)
        XCTAssertFalse(InputValidator.validateReferenceNumber(String(repeating: "R", count: 61)).isValid)
    }
}
