import XCTest
@testable import RigLog

final class NextDueCalculatorTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    func testAdvancesDateByIntervalMonths() {
        let completed = calendar.date(from: DateComponents(year: 2026, month: 1, day: 15))!
        let result = NextDueCalculator.nextDue(
            completedOn: completed,
            completedOdometer: 40_000,
            intervalMonths: 6,
            intervalDistance: nil,
            calendar: calendar
        )
        let expected = calendar.date(from: DateComponents(year: 2026, month: 7, day: 15))!
        XCTAssertEqual(result.dueDate, expected)
        XCTAssertNil(result.dueOdometer)
    }

    func testAdvancesMileageByIntervalDistance() {
        let completed = calendar.date(from: DateComponents(year: 2026, month: 3, day: 1))!
        let result = NextDueCalculator.nextDue(
            completedOn: completed,
            completedOdometer: 42_000,
            intervalMonths: nil,
            intervalDistance: 5_000,
            calendar: calendar
        )
        XCTAssertNil(result.dueDate)
        XCTAssertEqual(result.dueOdometer, 47_000)
    }

    func testAdvancesBothDateAndMileage() {
        let completed = calendar.date(from: DateComponents(year: 2026, month: 4, day: 10))!
        let result = NextDueCalculator.nextDue(
            completedOn: completed,
            completedOdometer: 30_000,
            intervalMonths: 12,
            intervalDistance: 12_000,
            calendar: calendar
        )
        let expected = calendar.date(from: DateComponents(year: 2027, month: 4, day: 10))!
        XCTAssertEqual(result.dueDate, expected)
        XCTAssertEqual(result.dueOdometer, 42_000)
    }

    func testOneShotReminderClearsDueValues() {
        let completed = calendar.date(from: DateComponents(year: 2026, month: 5, day: 1))!
        let result = NextDueCalculator.nextDue(
            completedOn: completed,
            completedOdometer: 18_500,
            intervalMonths: nil,
            intervalDistance: nil,
            calendar: calendar
        )
        XCTAssertNil(result.dueDate)
        XCTAssertNil(result.dueOdometer)
    }

    func testZeroOrNegativeIntervalsAreIgnored() {
        let completed = calendar.date(from: DateComponents(year: 2026, month: 5, day: 1))!
        let result = NextDueCalculator.nextDue(
            completedOn: completed,
            completedOdometer: 10_000,
            intervalMonths: 0,
            intervalDistance: -100,
            calendar: calendar
        )
        XCTAssertNil(result.dueDate)
        XCTAssertNil(result.dueOdometer)
    }

    func testInitialDueMatchesNextDueFromStartReadings() {
        let start = calendar.date(from: DateComponents(year: 2026, month: 2, day: 1))!
        let initial = NextDueCalculator.initialDue(
            from: start,
            startOdometer: 20_000,
            intervalMonths: 3,
            intervalDistance: 3_000,
            calendar: calendar
        )
        let next = NextDueCalculator.nextDue(
            completedOn: start,
            completedOdometer: 20_000,
            intervalMonths: 3,
            intervalDistance: 3_000,
            calendar: calendar
        )
        XCTAssertEqual(initial, next)
        XCTAssertEqual(initial.dueOdometer, 23_000)
    }

    func testFreeVehicleLimit() {
        XCTAssertTrue(ProAccess.canAddVehicle(currentCount: 0, isPro: false))
        XCTAssertFalse(ProAccess.canAddVehicle(currentCount: 1, isPro: false))
        XCTAssertTrue(ProAccess.canAddVehicle(currentCount: 4, isPro: true))
        XCTAssertTrue(ProAccess.requiresPaywallToAddVehicle(currentCount: 1, isPro: false))
    }
}
