import Foundation
import UserNotifications

@MainActor
final class NotificationService {
    static let shared = NotificationService()

    private let center = UNUserNotificationCenter.current()

    func authorizationStatus() async -> UNAuthorizationStatus {
        await center.notificationSettings().authorizationStatus
    }

    @discardableResult
    func requestAuthorizationIfNeeded() async -> Bool {
        let status = await authorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            do {
                return try await center.requestAuthorization(options: [.alert, .sound, .badge])
            } catch {
                return false
            }
        @unknown default:
            return false
        }
    }

    func sync(reminder: MaintenanceReminder) async {
        cancel(reminderID: reminder.id)
        guard reminder.notificationsEnabled, reminder.hasSchedule else { return }

        let granted = await requestAuthorizationIfNeeded()
        guard granted else { return }

        let vehicleName = reminder.vehicle?.name ?? "Your RV"
        let content = UNMutableNotificationContent()
        content.title = reminder.title
        content.sound = .default
        content.userInfo = ["reminderID": reminder.id.uuidString]

        if let dueDate = reminder.dueDate {
            content.body = "\(vehicleName): \(reminder.title) is due."
            let trigger = dateTrigger(for: dueDate)
            let request = UNNotificationRequest(
                identifier: dateIdentifier(for: reminder.id),
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        } else if reminder.dueOdometer != nil {
            content.body = "\(vehicleName): check mileage for \(reminder.title)."
            if reminder.urgency() == .overdue {
                let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
                let request = UNNotificationRequest(
                    identifier: mileageIdentifier(for: reminder.id),
                    content: content,
                    trigger: trigger
                )
                try? await center.add(request)
            }
        }
    }

    func notifyIfMileageDue(vehicle: Vehicle) async {
        let dueReminders = vehicle.reminderList.filter { reminder in
            reminder.notificationsEnabled && reminder.urgency() == .overdue && reminder.dueOdometer != nil
        }
        guard !dueReminders.isEmpty else { return }
        let granted = await requestAuthorizationIfNeeded()
        guard granted else { return }

        for reminder in dueReminders {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = "\(vehicle.name) has reached the mileage for this service."
            content.sound = .default
            let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 1, repeats: false)
            let request = UNNotificationRequest(
                identifier: mileageIdentifier(for: reminder.id),
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }
    }

    func cancel(reminderID: UUID) {
        center.removePendingNotificationRequests(withIdentifiers: [
            dateIdentifier(for: reminderID),
            mileageIdentifier(for: reminderID)
        ])
        center.removeDeliveredNotifications(withIdentifiers: [
            dateIdentifier(for: reminderID),
            mileageIdentifier(for: reminderID)
        ])
    }

    func rescheduleAll(reminders: [MaintenanceReminder]) async {
        for reminder in reminders {
            await sync(reminder: reminder)
        }
    }

    private func dateTrigger(for dueDate: Date) -> UNNotificationTrigger {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: Date())
        let startOfDue = calendar.startOfDay(for: dueDate)

        if startOfDue < startOfToday {
            return UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        }

        var components = calendar.dateComponents([.year, .month, .day], from: dueDate)
        components.hour = 9
        components.minute = 0
        if let fireDate = calendar.date(from: components), fireDate <= Date() {
            return UNTimeIntervalNotificationTrigger(timeInterval: 2, repeats: false)
        }
        return UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
    }

    private func dateIdentifier(for id: UUID) -> String {
        "riglog.reminder.date.\(id.uuidString)"
    }

    private func mileageIdentifier(for id: UUID) -> String {
        "riglog.reminder.miles.\(id.uuidString)"
    }
}
