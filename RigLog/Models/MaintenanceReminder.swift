import Foundation
import SwiftData

@Model
final class MaintenanceReminder {
    var id: UUID = UUID()
    var title: String = ""
    var categoryRaw: String = MaintenanceCategory.other.rawValue
    var dueDate: Date?
    var dueOdometer: Double?
    var intervalMonths: Int?
    var intervalDistance: Double?
    var notificationsEnabled: Bool = true
    var notes: String = ""
    var createdAt: Date = Date()
    var lastCompletedDate: Date?
    var lastCompletedOdometer: Double?
    var vehicle: Vehicle?

    var category: MaintenanceCategory {
        get { MaintenanceCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var hasSchedule: Bool {
        dueDate != nil || dueOdometer != nil
    }

    init(
        id: UUID = UUID(),
        title: String = "",
        category: MaintenanceCategory = .other,
        dueDate: Date? = nil,
        dueOdometer: Double? = nil,
        intervalMonths: Int? = nil,
        intervalDistance: Double? = nil,
        notificationsEnabled: Bool = true,
        notes: String = "",
        createdAt: Date = Date(),
        lastCompletedDate: Date? = nil,
        lastCompletedOdometer: Double? = nil,
        vehicle: Vehicle? = nil
    ) {
        self.id = id
        self.title = title
        self.categoryRaw = category.rawValue
        self.dueDate = dueDate
        self.dueOdometer = dueOdometer
        self.intervalMonths = intervalMonths
        self.intervalDistance = intervalDistance
        self.notificationsEnabled = notificationsEnabled
        self.notes = notes
        self.createdAt = createdAt
        self.lastCompletedDate = lastCompletedDate
        self.lastCompletedOdometer = lastCompletedOdometer
        self.vehicle = vehicle
    }

    func urgency(now: Date = Date(), calendar: Calendar = .current) -> ReminderUrgency {
        ReminderUrgencyCalculator.urgency(
            dueDate: dueDate,
            dueOdometer: dueOdometer,
            currentOdometer: vehicle?.currentOdometer ?? 0,
            distanceUnit: vehicle?.distanceUnit ?? .miles,
            now: now,
            calendar: calendar
        )
    }
}
