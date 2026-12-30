import SwiftData
import SwiftUI
import UIKit

struct VehicleDetailView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext
    @Bindable var vehicle: Vehicle

    @State private var showEditor = false
    @State private var showOdometer = false
    @State private var showAddRecord = false
    @State private var showAddReminder = false
    @State private var showPDF = false
    @State private var editingReminder: MaintenanceReminder?
    @State private var completingReminder: MaintenanceReminder?
    @State private var confirmDelete = false

    var body: some View {
        List {
            Section {
                VehicleCoverBanner(vehicle: vehicle)
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                    .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
            }

            Section("Profile") {
                LabeledContent("Type", value: vehicle.rvType.rawValue)
                LabeledContent("Year / Make / Model", value: vehicle.yearMakeModel)
                LabeledContent("VIN", value: vehicle.vin.nilIfEmpty ?? "Not set")
                LabeledContent("Plate", value: vehicle.licensePlate.nilIfEmpty ?? "Not set")
                LabeledContent("Odometer", value: RigLogFormatters.odometer(vehicle.currentOdometer, unit: vehicle.distanceUnit))
                LabeledContent("Generator", value: RigLogFormatters.hours(vehicle.generatorHours))
                if !vehicle.notes.isEmpty {
                    Text(vehicle.notes)
                }
            }

            Section("Rig Binder") {
                NavigationLink {
                    RigBinderView(vehicle: vehicle)
                } label: {
                    HStack {
                        Label("Documents & Equipment", systemImage: "folder.fill")
                        Spacer()
                        Text("\(vehicle.documentList.count)")
                            .foregroundStyle(.secondary)
                    }
                }
                if vehicle.documentList.isEmpty {
                    Text("Store insurance, registration, roadside numbers, manuals, and appliance specs offline.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vehicle.documentList.sorted(by: { $0.createdAt > $1.createdAt }).prefix(3), id: \.id) { document in
                        NavigationLink {
                            RigDocumentDetailView(document: document)
                        } label: {
                            RigDocumentRow(document: document)
                        }
                    }
                }
            }

            Section("Actions") {
                Button("Update Odometer", systemImage: "speedometer") { showOdometer = true }
                Button("Log Service", systemImage: "wrench.and.screwdriver") { showAddRecord = true }
                Button("Add Reminder", systemImage: "bell.badge") { showAddReminder = true }
                Button("Resale History PDF", systemImage: "doc.richtext") { showPDF = true }
                Button("Use as Primary RV for Widget", systemImage: "star") {
                    WidgetSnapshotWriter.setPrimaryVehicleID(vehicle.id)
                    WidgetSnapshotWriter.refresh(context: modelContext)
                }
            }

            Section("Reminders") {
                if vehicle.reminderList.isEmpty {
                    Text("No reminders yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(vehicle.reminderList.sorted(by: { $0.urgency() < $1.urgency() }), id: \.id) { reminder in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(reminder.title).font(.headline)
                                Spacer()
                                Text(reminder.urgency().title)
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(RigLogTheme.urgencyColor(reminder.urgency()))
                            }
                            Text(
                                RigLogFormatters.dueDescription(
                                    dueDate: reminder.dueDate,
                                    dueOdometer: reminder.dueOdometer,
                                    currentOdometer: vehicle.currentOdometer,
                                    unit: vehicle.distanceUnit
                                )
                            )
                            .font(.caption)
                            .foregroundStyle(.secondary)
                            Button {
                                completingReminder = reminder
                            } label: {
                                Label("Mark Completed", systemImage: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.borderedProminent)
                            .tint(RigLogTheme.forest)
                            .controlSize(.regular)
                            Button("Edit") { editingReminder = reminder }
                                .buttonStyle(.bordered)
                                .controlSize(.small)
                        }
                        .padding(.vertical, 4)
                    }
                    .onDelete(perform: deleteReminders)
                }
            }

            Section("Recent Service") {
                let recent = vehicle.recordList.sorted { $0.serviceDate > $1.serviceDate }
                if recent.isEmpty {
                    Text("No service records yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(recent.prefix(8), id: \.id) { record in
                        NavigationLink {
                            MaintenanceRecordDetailView(record: record)
                        } label: {
                            LogbookRow(record: record)
                        }
                    }
                }
            }

            Section {
                Button("Delete RV", role: .destructive) { confirmDelete = true }
            }
        }
        .navigationTitle(vehicle.name)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showEditor = true }
            }
        }
        .sheet(isPresented: $showEditor) { VehicleFormView(vehicle: vehicle) }
        .sheet(isPresented: $showOdometer) { OdometerUpdateSheet(vehicle: vehicle) }
        .sheet(isPresented: $showAddRecord) { MaintenanceRecordFormView(vehicle: vehicle) }
        .sheet(isPresented: $showAddReminder) { ReminderFormView(vehicle: vehicle) }
        .sheet(isPresented: $showPDF) { PDFPreviewView(vehicle: vehicle) }
        .sheet(item: $editingReminder) { reminder in
            ReminderFormView(vehicle: vehicle, reminder: reminder)
        }
        .sheet(item: $completingReminder) { reminder in
            MarkCompletedSheet(reminder: reminder)
        }
        .confirmationDialog("Delete this RV and its history?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete RV", role: .destructive) {
                for reminder in vehicle.reminderList {
                    NotificationService.shared.cancel(reminderID: reminder.id)
                }
                modelContext.delete(vehicle)
                RigLogPersistence.save(modelContext)
                dismiss()
            }
        }
    }

    private func deleteReminders(at offsets: IndexSet) {
        let sorted = vehicle.reminderList.sorted(by: { $0.urgency() < $1.urgency() })
        for index in offsets {
            let reminder = sorted[index]
            NotificationService.shared.cancel(reminderID: reminder.id)
            modelContext.delete(reminder)
        }
        RigLogPersistence.save(modelContext)
    }
}
