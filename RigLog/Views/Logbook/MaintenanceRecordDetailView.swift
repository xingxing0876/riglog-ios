import SwiftData
import SwiftUI
import UIKit

struct MaintenanceRecordDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    let record: MaintenanceRecord

    @State private var showEditor = false
    @State private var confirmDelete = false

    var body: some View {
        List {
            Section("Service") {
                LabeledContent("Task", value: record.title)
                LabeledContent("Category", value: record.category.rawValue)
                LabeledContent("Date", value: RigLogFormatters.longDate.string(from: record.serviceDate))
                if let vehicle = record.vehicle {
                    LabeledContent("RV", value: vehicle.name)
                    LabeledContent("Odometer", value: RigLogFormatters.odometer(record.odometerAtService, unit: vehicle.distanceUnit))
                }
                LabeledContent("Generator", value: RigLogFormatters.hours(record.generatorHoursAtService))
            }

            Section("Cost") {
                LabeledContent("Amount", value: RigLogFormatters.currency(record.cost, code: record.currencyCode))
                LabeledContent("Performed By", value: record.isDIY ? "DIY" : (record.serviceProvider.nilIfEmpty ?? "Shop"))
            }

            if !record.notes.isEmpty {
                Section("Notes") {
                    Text(record.notes)
                }
            }

            if let data = record.receiptImageData, let image = UIImage(data: data) {
                Section("Receipt") {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                }
            }
        }
        .navigationTitle(record.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showEditor = true }
            }
            ToolbarItem(placement: .destructiveAction) {
                Button("Delete", role: .destructive) { confirmDelete = true }
            }
        }
        .sheet(isPresented: $showEditor) {
            if let vehicle = record.vehicle {
                MaintenanceRecordFormView(vehicle: vehicle, record: record)
            }
        }
        .confirmationDialog("Delete this service record?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Record", role: .destructive) {
                modelContext.delete(record)
                RigLogPersistence.save(modelContext)
                dismiss()
            }
        }
    }
}
