import Foundation

enum CSVExportService {
    static func makeBackupCSV(vehicles: [Vehicle], checklists: [TripChecklist] = []) -> String {
        var rows: [String] = []
        rows.append("# RigLog backup exported \(RigLogFormatters.shortDate.string(from: Date()))")
        rows.append("")
        rows.append("## Vehicles")
        rows.append(csvLine([
            "id", "name", "rvType", "year", "make", "model", "vin", "licensePlate",
            "currentOdometer", "distanceUnit", "generatorHours", "notes", "createdAt"
        ]))
        for vehicle in vehicles.sorted(by: { $0.createdAt < $1.createdAt }) {
            rows.append(csvLine([
                vehicle.id.uuidString,
                vehicle.name,
                vehicle.rvType.rawValue,
                String(vehicle.year),
                vehicle.make,
                vehicle.model,
                vehicle.vin,
                vehicle.licensePlate,
                String(vehicle.currentOdometer),
                vehicle.distanceUnit.rawValue,
                String(vehicle.generatorHours),
                vehicle.notes,
                iso(vehicle.createdAt)
            ]))
        }

        rows.append("")
        rows.append("## Maintenance Records")
        rows.append(csvLine([
            "id", "vehicleID", "vehicleName", "title", "category", "serviceDate",
            "odometerAtService", "generatorHoursAtService", "cost", "currencyCode",
            "isDIY", "serviceProvider", "notes", "hasReceipt"
        ]))
        for vehicle in vehicles {
            for record in vehicle.recordList.sorted(by: { $0.serviceDate < $1.serviceDate }) {
                rows.append(csvLine([
                    record.id.uuidString,
                    vehicle.id.uuidString,
                    vehicle.name,
                    record.title,
                    record.category.rawValue,
                    iso(record.serviceDate),
                    String(record.odometerAtService),
                    String(record.generatorHoursAtService),
                    String(record.cost),
                    record.currencyCode,
                    record.isDIY ? "true" : "false",
                    record.serviceProvider,
                    record.notes,
                    record.receiptImageData == nil ? "false" : "true"
                ]))
            }
        }

        rows.append("")
        rows.append("## Reminders")
        rows.append(csvLine([
            "id", "vehicleID", "vehicleName", "title", "category", "dueDate", "dueOdometer",
            "intervalMonths", "intervalDistance", "notificationsEnabled", "notes"
        ]))
        for vehicle in vehicles {
            for reminder in vehicle.reminderList.sorted(by: { $0.title < $1.title }) {
                rows.append(csvLine([
                    reminder.id.uuidString,
                    vehicle.id.uuidString,
                    vehicle.name,
                    reminder.title,
                    reminder.category.rawValue,
                    reminder.dueDate.map(iso) ?? "",
                    reminder.dueOdometer.map { String($0) } ?? "",
                    reminder.intervalMonths.map(String.init) ?? "",
                    reminder.intervalDistance.map { String($0) } ?? "",
                    reminder.notificationsEnabled ? "true" : "false",
                    reminder.notes
                ]))
            }
        }

        rows.append("")
        rows.append("## Rig Binder Documents")
        rows.append(csvLine([
            "id", "vehicleID", "vehicleName", "title", "category", "referenceNumber",
            "expirationDate", "notes", "attachmentFilename", "attachmentIsPDF", "hasAttachment", "createdAt"
        ]))
        for vehicle in vehicles {
            for document in vehicle.documentList.sorted(by: { $0.createdAt < $1.createdAt }) {
                rows.append(csvLine([
                    document.id.uuidString,
                    vehicle.id.uuidString,
                    vehicle.name,
                    document.title,
                    document.category.rawValue,
                    document.referenceNumber,
                    document.expirationDate.map(iso) ?? "",
                    document.notes,
                    document.attachmentFilename ?? "",
                    document.attachmentIsPDF ? "true" : "false",
                    document.hasAttachment ? "true" : "false",
                    iso(document.createdAt)
                ]))
            }
        }

        rows.append("")
        rows.append("## Checklists")
        rows.append(csvLine([
            "checklistID", "checklistTitle", "itemID", "itemTitle", "isChecked", "sortOrder"
        ]))
        for checklist in checklists.sorted(by: { $0.sortOrder < $1.sortOrder }) {
            if checklist.sortedItems.isEmpty {
                rows.append(csvLine([
                    checklist.id.uuidString,
                    checklist.title,
                    "",
                    "",
                    "",
                    String(checklist.sortOrder)
                ]))
            } else {
                for item in checklist.sortedItems {
                    rows.append(csvLine([
                        checklist.id.uuidString,
                        checklist.title,
                        item.id.uuidString,
                        item.title,
                        item.isChecked ? "true" : "false",
                        String(item.sortOrder)
                    ]))
                }
            }
        }

        return rows.joined(separator: "\n")
    }

    static func writeTemporaryBackup(vehicles: [Vehicle], checklists: [TripChecklist] = []) throws -> URL {
        let csv = makeBackupCSV(vehicles: vehicles, checklists: checklists)
        let filename = "RigLog-Backup-\(RigLogFormatters.shortDate.string(from: Date())).csv"
        let url = FileManager.default.temporaryDirectory.appendingPathComponent(filename)
        try csv.data(using: .utf8)?.write(to: url, options: .atomic)
        return url
    }

    private static func csvLine(_ fields: [String]) -> String {
        fields.map(escape).joined(separator: ",")
    }

    private static func escape(_ field: String) -> String {
        if field.contains(",") || field.contains("\"") || field.contains("\n") || field.contains("\r") {
            return "\"\(field.replacingOccurrences(of: "\"", with: "\"\""))\""
        }
        return field
    }

    private static func iso(_ date: Date) -> String {
        ISO8601DateFormatter().string(from: date)
    }
}
