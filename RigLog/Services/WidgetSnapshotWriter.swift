import Foundation
import SwiftData
import WidgetKit

enum WidgetSnapshotWriter {
    static func refresh(context: ModelContext) {
        let descriptor = FetchDescriptor<Vehicle>(sortBy: [SortDescriptor(\.createdAt)])
        let vehicles = (try? context.fetch(descriptor)) ?? []
        refresh(vehicles: vehicles)
    }

    static func refresh(vehicles: [Vehicle]) {
        let snapshot = makeSnapshot(vehicles: vehicles)
        WidgetSnapshotStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func makeSnapshot(vehicles: [Vehicle], now: Date = Date()) -> WidgetSnapshot {
        guard !vehicles.isEmpty else { return .emptyGarage }

        let primary = resolvePrimary(from: vehicles)
        let ranked = vehicles
            .flatMap { vehicle in
                vehicle.reminderList.compactMap { reminder -> RankedReminder? in
                    guard reminder.hasSchedule else { return nil }
                    return RankedReminder(vehicle: vehicle, reminder: reminder, now: now)
                }
            }
            .sorted { lhs, rhs in
                if lhs.urgency != rhs.urgency { return lhs.urgency < rhs.urgency }
                let leftDate = lhs.reminder.dueDate ?? .distantFuture
                let rightDate = rhs.reminder.dueDate ?? .distantFuture
                if leftDate != rightDate { return leftDate < rightDate }
                let leftMiles = (lhs.reminder.dueOdometer ?? .greatestFiniteMagnitude) - lhs.vehicle.currentOdometer
                let rightMiles = (rhs.reminder.dueOdometer ?? .greatestFiniteMagnitude) - rhs.vehicle.currentOdometer
                return leftMiles < rightMiles
            }

        let overdueCount = ranked.filter { $0.urgency == .overdue }.count
        let dueSoonCount = ranked.filter { $0.urgency == .dueSoon }.count
        let focus = ranked.first(where: { $0.vehicle.id == primary.id }) ?? ranked.first

        if let focus {
            return WidgetSnapshot(
                vehicleName: focus.vehicle.name,
                vehicleSubtitle: focus.vehicle.yearMakeModel,
                taskTitle: focus.reminder.title,
                urgencyLabel: focus.urgency.title,
                dueDescription: RigLogFormatters.dueDescription(
                    dueDate: focus.reminder.dueDate,
                    dueOdometer: focus.reminder.dueOdometer,
                    currentOdometer: focus.vehicle.currentOdometer,
                    unit: focus.vehicle.distanceUnit
                ),
                overdueCount: overdueCount,
                dueSoonCount: dueSoonCount,
                updatedAt: now
            )
        }

        return WidgetSnapshot(
            vehicleName: primary.name,
            vehicleSubtitle: primary.yearMakeModel,
            taskTitle: "No upcoming maintenance",
            urgencyLabel: "On track",
            dueDescription: "Add a reminder to see the next service here.",
            overdueCount: 0,
            dueSoonCount: 0,
            updatedAt: now
        )
    }

    static func resolvePrimary(from vehicles: [Vehicle]) -> Vehicle {
        if let stored = AppGroup.defaults.string(forKey: AppGroup.primaryVehicleIDKey)
            ?? UserDefaults.standard.string(forKey: AppGroup.primaryVehicleIDKey),
           let uuid = UUID(uuidString: stored),
           let match = vehicles.first(where: { $0.id == uuid }) {
            return match
        }
        return vehicles.sorted { $0.createdAt < $1.createdAt }[0]
    }

    static func setPrimaryVehicleID(_ id: UUID) {
        AppGroup.defaults.set(id.uuidString, forKey: AppGroup.primaryVehicleIDKey)
        UserDefaults.standard.set(id.uuidString, forKey: AppGroup.primaryVehicleIDKey)
    }

    private struct RankedReminder {
        let vehicle: Vehicle
        let reminder: MaintenanceReminder
        let urgency: ReminderUrgency

        init(vehicle: Vehicle, reminder: MaintenanceReminder, now: Date) {
            self.vehicle = vehicle
            self.reminder = reminder
            self.urgency = reminder.urgency(now: now)
        }
    }
}
