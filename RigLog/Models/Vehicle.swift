import Foundation
import SwiftData

@Model
final class Vehicle {
    var id: UUID = UUID()
    var name: String = ""
    var rvTypeRaw: String = RVType.classC.rawValue
    var year: Int = 0
    var make: String = ""
    var model: String = ""
    var vin: String = ""
    var licensePlate: String = ""
    var currentOdometer: Double = 0
    var distanceUnitRaw: String = DistanceUnit.miles.rawValue
    var generatorHours: Double = 0
    var notes: String = ""
    var createdAt: Date = Date()
    var isSample: Bool = false
    @Attribute(.externalStorage)
    var coverPhotoData: Data?

    @Relationship(deleteRule: .cascade, inverse: \MaintenanceRecord.vehicle)
    var records: [MaintenanceRecord]? = []

    @Relationship(deleteRule: .cascade, inverse: \MaintenanceReminder.vehicle)
    var reminders: [MaintenanceReminder]? = []

    @Relationship(deleteRule: .cascade, inverse: \RigDocument.vehicle)
    var documents: [RigDocument]? = []

    var recordList: [MaintenanceRecord] {
        get { records ?? [] }
        set { records = newValue }
    }

    var reminderList: [MaintenanceReminder] {
        get { reminders ?? [] }
        set { reminders = newValue }
    }

    var documentList: [RigDocument] {
        get { documents ?? [] }
        set { documents = newValue }
    }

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

    /// Sample RVs are flagged on create. Older sample loads are recognized by the original name and VIN.
    var isSampleVehicle: Bool {
        isSample || (vin == SampleVehicleIdentity.vin && name == SampleVehicleIdentity.name)
    }

    init(
        id: UUID = UUID(),
        name: String = "",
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
        isSample: Bool = false,
        coverPhotoData: Data? = nil,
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
        self.isSample = isSample
        self.coverPhotoData = coverPhotoData
        self.records = records
        self.reminders = reminders
        self.documents = documents
    }
}

enum SampleVehicleIdentity {
    static let vin = "1FDWE35S98DA12345"
    static let name = "Wanderer"
}

extension String {
    var nilIfEmpty: String? {
        let trimmed = trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }
}
