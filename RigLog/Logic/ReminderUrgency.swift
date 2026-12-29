import Foundation

enum ReminderUrgency: Int, Comparable, Codable, Sendable {
    case overdue = 0
    case dueSoon = 1
    case upcoming = 2
    case unscheduled = 3

    static func < (lhs: ReminderUrgency, rhs: ReminderUrgency) -> Bool {
        lhs.rawValue < rhs.rawValue
    }

    var title: String {
        switch self {
        case .overdue: return "Overdue"
        case .dueSoon: return "Due Soon"
        case .upcoming: return "Upcoming"
        case .unscheduled: return "Unscheduled"
        }
    }

    var symbolName: String {
        switch self {
        case .overdue: return "exclamationmark.triangle.fill"
        case .dueSoon: return "clock.badge.exclamationmark.fill"
        case .upcoming: return "calendar"
        case .unscheduled: return "bell.slash"
        }
    }
}

enum ReminderUrgencyCalculator {
    static let dueSoonDayWindow = 30

    static func urgency(
        dueDate: Date?,
        dueOdometer: Double?,
        currentOdometer: Double,
        distanceUnit: DistanceUnit,
        now: Date = Date(),
        calendar: Calendar = .current
    ) -> ReminderUrgency {
        let dateUrgency = urgency(forDueDate: dueDate, now: now, calendar: calendar)
        let mileageUrgency = urgency(
            forDueOdometer: dueOdometer,
            currentOdometer: currentOdometer,
            distanceUnit: distanceUnit
        )

        switch (dateUrgency, mileageUrgency) {
        case (nil, nil):
            return .unscheduled
        case (let date?, nil):
            return date
        case (nil, let miles?):
            return miles
        case (let date?, let miles?):
            return min(date, miles)
        }
    }

    static func urgency(
        forDueDate dueDate: Date?,
        now: Date,
        calendar: Calendar
    ) -> ReminderUrgency? {
        guard let dueDate else { return nil }
        let startOfToday = calendar.startOfDay(for: now)
        let startOfDue = calendar.startOfDay(for: dueDate)
        if startOfDue < startOfToday {
            return .overdue
        }
        guard let soonLimit = calendar.date(byAdding: .day, value: dueSoonDayWindow, to: startOfToday) else {
            return .upcoming
        }
        if startOfDue <= soonLimit {
            return .dueSoon
        }
        return .upcoming
    }

    static func urgency(
        forDueOdometer dueOdometer: Double?,
        currentOdometer: Double,
        distanceUnit: DistanceUnit
    ) -> ReminderUrgency? {
        guard let dueOdometer else { return nil }
        if currentOdometer >= dueOdometer {
            return .overdue
        }
        let remaining = dueOdometer - currentOdometer
        // Always compare against the 500-mile window. Kilometer vehicles convert
        // remaining distance to miles first so 804.67 km is treated as due soon.
        // A tiny tolerance absorbs binary floating-point drift at the exact boundary
        // (for example 10_000 + 804.672 - 10_000).
        let remainingMiles = distanceUnit.convertedDistance(remaining, to: .miles)
        if remainingMiles <= 500 + 0.000_001 {
            return .dueSoon
        }
        return .upcoming
    }

    static func sortKey(
        dueDate: Date?,
        dueOdometer: Double?,
        currentOdometer: Double,
        now: Date = Date()
    ) -> (Int, TimeInterval, Double) {
        let urgency = urgency(
            dueDate: dueDate,
            dueOdometer: dueOdometer,
            currentOdometer: currentOdometer,
            distanceUnit: .miles,
            now: now
        )
        let dateScore = dueDate?.timeIntervalSince(now) ?? .greatestFiniteMagnitude
        let mileScore = dueOdometer.map { $0 - currentOdometer } ?? .greatestFiniteMagnitude
        return (urgency.rawValue, dateScore, mileScore)
    }
}
