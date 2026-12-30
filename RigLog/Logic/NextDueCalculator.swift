import Foundation

struct NextDueResult: Equatable, Sendable {
    var dueDate: Date?
    var dueOdometer: Double?
}

enum NextDueCalculator {
    /// Advances a reminder after service. Intervals are applied from the completion date and odometer.
    /// When an interval is missing, the corresponding due value is cleared so a one-shot reminder does not stay overdue.
    static func nextDue(
        completedOn: Date,
        completedOdometer: Double,
        intervalMonths: Int?,
        intervalDistance: Double?,
        calendar: Calendar = .current
    ) -> NextDueResult {
        var nextDate: Date?
        var nextOdometer: Double?

        if let intervalMonths, intervalMonths > 0 {
            nextDate = calendar.date(byAdding: .month, value: intervalMonths, to: completedOn)
        }

        if let intervalDistance, intervalDistance > 0 {
            nextOdometer = completedOdometer + intervalDistance
        }

        return NextDueResult(dueDate: nextDate, dueOdometer: nextOdometer)
    }

    static func initialDue(
        from startDate: Date,
        startOdometer: Double,
        intervalMonths: Int?,
        intervalDistance: Double?,
        calendar: Calendar = .current
    ) -> NextDueResult {
        nextDue(
            completedOn: startDate,
            completedOdometer: startOdometer,
            intervalMonths: intervalMonths,
            intervalDistance: intervalDistance,
            calendar: calendar
        )
    }
}
