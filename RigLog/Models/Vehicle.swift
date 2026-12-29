import Foundation
import SwiftData

@Model
final class Vehicle {
    var id: UUID
    var name: String
    var rvTypeRaw: String
    var year: Int
    var make: String
    var model: String
    var vin: String
    var licensePlate: String
    var currentOdometer: Double
    var distanceUnitRaw: String
    var generatorHours: Double
    var notes: String
    var createdAt: Date

    @Relationship(deleteRule: .cascade, inverse: \MaintenanceRecord.vehicle)
    var records: [MaintenanceRecord]

    @Relationship(deleteRule: .cascade, inverse: \MaintenanceReminder.vehicle)
    var reminders: [MaintenanceReminder]

    @Relationship(deleteRule: .cascade, inverse: \RigDocument.vehicle)
    var documents: [RigDocument]

    var rvType: RVType {
        get { RVType(rawValue: rvTypeRaw) ?? .classC }
        set { rvTypeRaw = newValue.rawValue }
    }

    var distanceUnit: DistanceUnit {
        get { DistanceUnit(rawValue: distanceUnitRaw) ?? .miles }
        set { distanceUnitRaw = newValue.rawValue }
    }

    var yearMakeModel: String {
        let parts = [year > 0 ? String(year) : nil, make.nilIfEmpty, model.nilIfEmpty]
            .compactMap { $0 }
        return parts.isEmpty ? "RV details not set" : parts.joined(separator: " ")
    }

    init(
        id: UUID = UUID(),
        name: String,
        rvType: RVType = .classC,
        year: Int = Calendar.current.component(.year, from: Date()),
        make: String = "",
        model: String = "",
        vin: String = "",
        licensePlate: String = "",
        currentOdometer: Double = 0,
        distanceUnit: DistanceUnit = .miles,
        generatorHours: Double = 0,
        notes: String = "",
        createdAt: Date = Date(),
        records: [MaintenanceRecord] = [],
        reminders: [MaintenanceReminder] = [],
        documents: [RigDocument] = []
    ) {
        self.id = id
        self.name = name
        self.rvTypeRaw = rvType.rawValue
        self.year = year
        self.make = make
        self.model = model
        self.vin = vin
        self.licensePlate = licensePlate
        self.currentOdometer = currentOdometer
        self.distanceUnitRaw = distanceUnit.rawValue
        self.generatorHours = generatorHours
        self.notes = notes
        self.createdAt = createdAt
        self.records = records
        self.reminders = reminders
        self.documents = documents
    }
}

extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
