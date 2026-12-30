import Foundation
import SwiftData

enum SampleDataLoader {
    static let sampleVIN = SampleVehicleIdentity.vin
    static let sampleName = SampleVehicleIdentity.name

    static func isSampleVehicle(_ vehicle: Vehicle) -> Bool {
        vehicle.isSampleVehicle
    }

    static func hasSampleVehicle(in vehicles: [Vehicle]) -> Bool {
        vehicles.contains(where: isSampleVehicle)
    }

    @MainActor
    static func removeSampleVehicles(from vehicles: [Vehicle], context: ModelContext) {
        let samples = vehicles.filter(isSampleVehicle)
        for vehicle in samples {
            for reminder in vehicle.reminderList {
                NotificationService.shared.cancel(reminderID: reminder.id)
            }
            context.delete(vehicle)
        }
        RigLogPersistence.save(context)
    }

    @MainActor
    static func loadIfAllowed(
        vehicles: [Vehicle],
        isPro: Bool,
        context: ModelContext,
        showPaywall: () -> Void
    ) {
        // Sample RVs do not count toward the free-tier vehicle limit.
        _ = isPro
        _ = showPaywall
        try? loadSampleRV(into: context)
    }

    @MainActor
    static func loadSampleRV(into context: ModelContext) throws {
        let calendar = Calendar.current
        let now = Date()
        let existing = try context.fetch(FetchDescriptor<Vehicle>())
        if let sample = existing.first(where: isSampleVehicle) {
            sample.isSample = true
            if sample.documentList.isEmpty {
                insertSampleDocuments(for: sample, calendar: calendar, now: now, context: context)
            }
            ChecklistSeeder.seedIfNeeded(context: context)
            try context.save()
            return
        }

        let vehicle = Vehicle(
            name: sampleName,
            rvType: .classB,
            year: 2019,
            make: "Winnebago",
            model: "Travato 59K",
            vin: sampleVIN,
            licensePlate: "RV-2048",
            currentOdometer: 42850,
            distanceUnit: .miles,
            generatorHours: 312,
            notes: "Weekend camper van. Roof resealed last spring. Prefer OEM filters.",
            isSample: true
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

        insertSampleDocuments(for: vehicle, calendar: calendar, now: now, context: context)
        ChecklistSeeder.seedIfNeeded(context: context)
        try context.save()
        WidgetSnapshotWriter.setPrimaryVehicleID(vehicle.id)
        WidgetSnapshotWriter.refresh(context: context)

        Task {
            await NotificationService.shared.rescheduleAll(reminders: vehicle.reminderList)
        }
    }

    @MainActor
    private static func insertSampleDocuments(
        for vehicle: Vehicle,
        calendar: Calendar,
        now: Date,
        context: ModelContext
    ) {
        let insuranceExpiry = calendar.date(byAdding: .month, value: 8, to: now)
        let documents = [
            RigDocument(
                title: "Roadside Assistance",
                category: .roadsideAssistance,
                referenceNumber: "1-800-555-0148",
                notes: "Keep the membership card in the cab. Have the VIN ready when you call.",
                vehicle: vehicle
            ),
            RigDocument(
                title: "Full-Timer Insurance Policy",
                category: .insurance,
                referenceNumber: "POL-RV-2048-9912",
                expirationDate: insuranceExpiry,
                notes: "Comprehensive coverage with roadside included. Review deductibles before a long trip.",
                vehicle: vehicle
            ),
            RigDocument(
                title: "Rooftop A/C & Fridge Specs",
                category: .applianceSpec,
                referenceNumber: "A/C  B59516.XX1C0  ·  Fridge RM8505",
                notes: "Rooftop A/C: Dometic Brisk II. Fridge: Dometic RM8505 absorption. Serial numbers are on the interior data plates.",
                vehicle: vehicle
            )
        ]
        documents.forEach { context.insert($0) }
    }
}
