import Foundation
import SwiftData

enum SampleDataLoader {
    static let sampleVIN = "1FDWE35S98DA12345"

    @MainActor
    static func loadIfAllowed(
        vehicles: [Vehicle],
        isPro: Bool,
        context: ModelContext,
        showPaywall: () -> Void
    ) {
        let alreadyLoaded = vehicles.contains { $0.vin == sampleVIN }
        if !alreadyLoaded && ProAccess.requiresPaywallToAddVehicle(currentCount: vehicles.count, isPro: isPro) {
            showPaywall()
            return
        }
        try? loadSampleRV(into: context)
    }

    @MainActor
    static func loadSampleRV(into context: ModelContext) throws {
        let existing = try context.fetch(FetchDescriptor<Vehicle>())
        if existing.contains(where: { $0.vin == sampleVIN }) {
            return
        }

        let calendar = Calendar.current
        let now = Date()
        let vehicle = Vehicle(
            name: "Wanderer",
            rvType: .classB,
            year: 2019,
            make: "Winnebago",
            model: "Travato 59K",
            vin: "1FDWE35S98DA12345",
            licensePlate: "RV-2048",
            currentOdometer: 42850,
            distanceUnit: .miles,
            generatorHours: 312,
            notes: "Weekend camper van. Roof resealed last spring. Prefer OEM filters."
        )
        context.insert(vehicle)

        let records: [(String, MaintenanceCategory, Int, Double, Double, Bool, String, String)] = [
            ("Roof Seal Inspection", .roofSeals, -40, 86, 42110, true, "", "Resealed the rear cap and bathroom vent. No soft spots found."),
            ("Oil & Filter Change", .engineChassis, -95, 142.50, 40120, false, "Front Range Ford", "Used 5W-30 full synthetic and Motorcraft filter."),
            ("Tire Pressure & Date Code Check", .tiresBrakes, -12, 0, 42790, true, "", "All four tires at 65 psi cold. DOT codes 2022."),
            ("Generator Service", .generator, -160, 218, 38940, false, "Mobile RV Care", "Oil, filter, and spark arrestor cleaned at 280 hours."),
            ("Battery & Solar Check", .batteriesSolar, -20, 34.80, 42600, true, "", "House batteries resting at 12.7V. Controller on AGM profile."),
            ("Black/Grey Tank Deep Clean", .plumbingWater, -55, 18.40, 41880, true, "", "Sensor clean completed after a sticky grey tank reading.")
        ]

        for item in records {
            let date = calendar.date(byAdding: .day, value: item.2, to: now) ?? now
            let record = MaintenanceRecord(
                title: item.0,
                category: item.1,
                serviceDate: date,
                odometerAtService: item.4,
                generatorHoursAtService: item.0 == "Generator Service" ? 280 : vehicle.generatorHours,
                cost: item.3,
                currencyCode: "USD",
                isDIY: item.5,
                serviceProvider: item.6,
                notes: item.7,
                vehicle: vehicle
            )
            context.insert(record)
        }

        let overdue = MaintenanceReminder(
            title: "Propane Leak Test",
            category: .hvacPropane,
            dueDate: calendar.date(byAdding: .day, value: -8, to: now),
            intervalMonths: 12,
            notes: "Annual leak test before peak camping season.",
            vehicle: vehicle
        )
        let dueSoonDate = MaintenanceReminder(
            title: "Roof Seal Inspection",
            category: .roofSeals,
            dueDate: calendar.date(byAdding: .day, value: 12, to: now),
            intervalMonths: 6,
            notes: "Check lap sealant after winter.",
            vehicle: vehicle
        )
        let dueSoonMiles = MaintenanceReminder(
            title: "Oil & Filter Change",
            category: .engineChassis,
            dueOdometer: 43100,
            intervalMonths: 12,
            intervalDistance: 5000,
            notes: "Due every 5,000 miles or 12 months.",
            vehicle: vehicle
        )
        let upcoming = MaintenanceReminder(
            title: "Wheel Bearing Repack",
            category: .tiresBrakes,
            dueDate: calendar.date(byAdding: .month, value: 5, to: now),
            dueOdometer: 52000,
            intervalMonths: 12,
            intervalDistance: 12000,
            vehicle: vehicle
        )

        [overdue, dueSoonDate, dueSoonMiles, upcoming].forEach { context.insert($0) }
        try context.save()
        WidgetSnapshotWriter.setPrimaryVehicleID(vehicle.id)
        WidgetSnapshotWriter.refresh(context: context)

        Task {
            await NotificationService.shared.rescheduleAll(reminders: vehicle.reminders)
        }
    }
}
