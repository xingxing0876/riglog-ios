import XCTest
@testable import RigLog

final class ReminderUrgencyTests: XCTestCase {
    private var calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0)!
        return calendar
    }()

    private var now: Date {
        calendar.date(from: DateComponents(year: 2026, month: 6, day: 15, hour: 12))!
    }

    func testOverdueByDate() {
        let due = calendar.date(from: DateComponents(year: 2026, month: 6, day: 14))!
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: due,
            dueOdometer: nil,
            currentOdometer: 10_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .overdue)
    }

    func testDueSoonByDateWithinThirtyDays() {
        let due = calendar.date(from: DateComponents(year: 2026, month: 7, day: 10))!
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: due,
            dueOdometer: nil,
            currentOdometer: 10_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .dueSoon)
    }

    func testDueTodayIsDueSoon() {
        let due = calendar.date(from: DateComponents(year: 2026, month: 6, day: 15))!
        let urgency = ReminderUrgencyCalculator.urgency(
            forDueDate: due,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .dueSoon)
    }

    func testUpcomingByDateBeyondThirtyDays() {
        let due = calendar.date(from: DateComponents(year: 2026, month: 8, day: 1))!
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: due,
            dueOdometer: nil,
            currentOdometer: 10_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .upcoming)
    }

    func testOverdueByMileage() {
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: nil,
            dueOdometer: 42_000,
            currentOdometer: 42_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .overdue)
    }

    func testDueSoonByMileageWithinFiveHundredMiles() {
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: nil,
            dueOdometer: 42_400,
            currentOdometer: 42_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .dueSoon)
    }

    func testUpcomingByMileageBeyondFiveHundredMiles() {
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: nil,
            dueOdometer: 43_000,
            currentOdometer: 42_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .upcoming)
    }

    func testKilometerDueSoonWindowUsesConvertedMiles() {
        let threshold = DistanceUnit.kilometers.dueSoonThreshold
        let dueSoon = ReminderUrgencyCalculator.urgency(
            forDueOdometer: 10_000 + threshold,
            currentOdometer: 10_000,
            distanceUnit: .kilometers
        )
        let upcoming = ReminderUrgencyCalculator.urgency(
            forDueOdometer: 10_000 + threshold + 1,
            currentOdometer: 10_000,
            distanceUnit: .kilometers
        )
        XCTAssertEqual(dueSoon, .dueSoon)
        XCTAssertEqual(upcoming, .upcoming)
        XCTAssertEqual(threshold, 804.672, accuracy: 0.000_001)

        let justInsideKilometers = ReminderUrgencyCalculator.urgency(
            forDueOdometer: 10_000 + 804.67,
            currentOdometer: 10_000,
            distanceUnit: .kilometers
        )
        let stillMilesWindowInKilometers = ReminderUrgencyCalculator.urgency(
            forDueOdometer: 10_500,
            currentOdometer: 10_000,
            distanceUnit: .kilometers
        )
        XCTAssertEqual(justInsideKilometers, .dueSoon)
        XCTAssertEqual(stillMilesWindowInKilometers, .dueSoon)
    }

    func testCombinedScheduleUsesTheMoreUrgentSignal() {
        let upcomingDate = calendar.date(from: DateComponents(year: 2026, month: 9, day: 1))!
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: upcomingDate,
            dueOdometer: 42_100,
            currentOdometer: 42_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .dueSoon)
    }

    func testUnscheduledWhenNoDueValuesExist() {
        let urgency = ReminderUrgencyCalculator.urgency(
            dueDate: nil,
            dueOdometer: nil,
            currentOdometer: 1_000,
            distanceUnit: .miles,
            now: now,
            calendar: calendar
        )
        XCTAssertEqual(urgency, .unscheduled)
    }

    func testUrgencySortOrder() {
        XCTAssertLessThan(ReminderUrgency.overdue, ReminderUrgency.dueSoon)
        XCTAssertLessThan(ReminderUrgency.dueSoon, ReminderUrgency.upcoming)
        XCTAssertLessThan(ReminderUrgency.upcoming, ReminderUrgency.unscheduled)
    }
}
