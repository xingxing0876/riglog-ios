import Foundation
import SwiftData

@Model
final class RigDocument {
    var id: UUID = UUID()
    var title: String = ""
    var categoryRaw: String = DocumentCategory.other.rawValue
    var referenceNumber: String = ""
    var expirationDate: Date?
    var notes: String = ""
    @Attribute(.externalStorage)
    var attachmentData: Data?
    var attachmentFilename: String?
    var attachmentIsPDF: Bool = false
    var createdAt: Date = Date()
    var vehicle: Vehicle?

    var category: DocumentCategory {
        get { DocumentCategory(rawValue: categoryRaw) ?? .other }
        set { categoryRaw = newValue.rawValue }
    }

    var hasAttachment: Bool {
        attachmentData != nil
    }

    var isExpired: Bool {
        guard let expirationDate else { return false }
        return expirationDate < Calendar.current.startOfDay(for: Date())
    }

    var isExpiringSoon: Bool {
        guard let expirationDate, !isExpired else { return false }
        let horizon = Calendar.current.date(byAdding: .day, value: 30, to: Date()) ?? Date()
        return expirationDate <= horizon
    }

    init(
        id: UUID = UUID(),
        title: String = "",
        category: DocumentCategory = .other,
        referenceNumber: String = "",
        expirationDate: Date? = nil,
        notes: String = "",
        attachmentData: Data? = nil,
        attachmentFilename: String? = nil,
        attachmentIsPDF: Bool = false,
        createdAt: Date = Date(),
        vehicle: Vehicle? = nil
    ) {
        self.id = id
        self.title = title
        self.categoryRaw = category.rawValue
        self.referenceNumber = referenceNumber
        self.expirationDate = expirationDate
        self.notes = notes
        self.attachmentData = attachmentData
        self.attachmentFilename = attachmentFilename
        self.attachmentIsPDF = attachmentIsPDF
        self.createdAt = createdAt
        self.vehicle = vehicle
    }
}
