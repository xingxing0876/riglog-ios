import Foundation
import SwiftData

@Model
final class MaintenanceRecord {
    var id: UUID = UUID()
    var title: String = ""
    var categoryRaw: String = MaintenanceCategory.other.rawValue
    var serviceDate: Date = Date()
    var odometerAtService: Double = 0
    var generatorHoursAtService: Double = 0
    var cost: Double = 0
    var currencyCode: String = SupportedCurrency.defaultCode
    var isDIY: Bool = true
    var serviceProvider: String = ""
    var notes: String = ""
    @Attribute(.externalStorage)
    var receiptImageData: Data?
    var vehicle: Vehicle?

    var category: MaintenanceCategory {
        get { MaintenanceCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    init(
        id: UUID = UUID(),
        title: String = "",
        category: MaintenanceCategory = .other,
        serviceDate: Date = Date(),
        odometerAtService: Double = 0,
        generatorHoursAtService: Double = 0,
        cost: Double = 0,
        currencyCode: String = SupportedCurrency.defaultCode,
        isDIY: Bool = true,
        serviceProvider: String = "",
        notes: String = "",
        receiptImageData: Data? = nil,
        vehicle: Vehicle? = nil
    ) {
        self.id = id
        self.title = title
        self.categoryRaw = category.rawValue
        self.serviceDate = serviceDate
        self.odometerAtService = odometerAtService
        self.generatorHoursAtService = generatorHoursAtService
        self.cost = cost
        self.currencyCode = currencyCode
        self.isDIY = isDIY
        self.serviceProvider = serviceProvider
        self.notes = notes
        self.receiptImageData = receiptImageData
        self.vehicle = vehicle
    }
}
