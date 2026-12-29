import SwiftData
import SwiftUI

struct MaintenanceRecordFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let vehicle: Vehicle
    var record: MaintenanceRecord?
    var template: MaintenanceTemplate?

    @State private var title = ""
    @State private var category: MaintenanceCategory = .other
    @State private var serviceDate = Date()
    @State private var odometerText = ""
    @State private var generatorHoursText = ""
    @State private var costText = ""
    @State private var currencyCode = Locale.current.currency?.identifier ?? "USD"
    @State private var isDIY = true
    @State private var serviceProvider = ""
    @State private var notes = ""
    @State private var receiptImageData: Data?
    @State private var validationMessage: String?
    @State private var createReminder = false
    @State private var reminderMonths = ""
    @State private var reminderDistance = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Service") {
                    TextField("Title", text: $title)
                    Picker("Category", selection: $category) {
                        ForEach(MaintenanceCategory.allCases) { item in
                            Label(item.rawValue, systemImage: item.symbolName).tag(item)
                        }
                    }
                    DatePicker("Date", selection: $serviceDate, displayedComponents: .date)
                    TextField("Odometer (\(vehicle.distanceUnit.abbreviation))", text: $odometerText)
                        .keyboardType(.decimalPad)
                    TextField("Generator Hours", text: $generatorHoursText)
                        .keyboardType(.decimalPad)
                }

                Section("Cost") {
                    TextField("Cost", text: $costText)
                        .keyboardType(.decimalPad)
                    TextField("Currency", text: $currencyCode)
                        .textInputAutocapitalization(.characters)
                    Toggle("DIY", isOn: $isDIY)
                    if !isDIY {
                        TextField("Service Provider", text: $serviceProvider)
                    }
                }

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...8)
                }

                PhotoAttachmentSection(imageData: $receiptImageData)

                if record == nil {
                    Section("Follow-up Reminder") {
                        Toggle("Create a reminder after saving", isOn: $createReminder)
                        if createReminder {
                            TextField("Repeat months", text: $reminderMonths)
                                .keyboardType(.numberPad)
                            TextField("Repeat distance (\(vehicle.distanceUnit.abbreviation))", text: $reminderDistance)
                                .keyboardType(.decimalPad)
                        }
                    }
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle(record == nil ? "Log Service" : "Edit Service")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear(perform: populate)
        }
    }

    private func populate() {
        if let record {
            title = record.title
            category = record.category
            serviceDate = record.serviceDate
            odometerText = String(format: "%.0f", record.odometerAtService)
            generatorHoursText = String(format: "%.1f", record.generatorHoursAtService)
            costText = record.cost == 0 ? "" : String(format: "%.2f", record.cost)
            currencyCode = record.currencyCode
            isDIY = record.isDIY
            serviceProvider = record.serviceProvider
            notes = record.notes
            receiptImageData = record.receiptImageData
        } else {
            odometerText = String(format: "%.0f", vehicle.currentOdometer)
            generatorHoursText = String(format: "%.1f", vehicle.generatorHours)
            if let template {
                title = template.title
                category = template.category
                notes = template.notes
                isDIY = template.prefersDIY
                if template.suggestedIntervalMonths != nil || template.suggestedIntervalDistanceMiles != nil {
                    createReminder = true
                    reminderMonths = template.suggestedIntervalMonths.map(String.init) ?? ""
                    if let miles = template.suggestedIntervalDistanceMiles {
                        let converted = DistanceUnit.miles.convertedDistance(miles, to: vehicle.distanceUnit)
                        reminderDistance = String(format: "%.0f", converted)
                    }
                }
            }
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = "Enter a service title."
            return
        }

        let odometer = Double(odometerText.replacingOccurrences(of: ",", with: "")) ?? vehicle.currentOdometer
        let hours = Double(generatorHoursText.replacingOccurrences(of: ",", with: "")) ?? vehicle.generatorHours
        let cost = Double(costText.replacingOccurrences(of: ",", with: "")) ?? 0
        let currency = currencyCode.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()

        let target = record ?? MaintenanceRecord(title: trimmed, vehicle: vehicle)
        if record == nil {
            modelContext.insert(target)
        }
        target.title = trimmed
        target.category = category
        target.serviceDate = serviceDate
        target.odometerAtService = odometer
        target.generatorHoursAtService = hours
        target.cost = cost
        target.currencyCode = currency.isEmpty ? "USD" : currency
        target.isDIY = isDIY
        target.serviceProvider = isDIY ? "" : serviceProvider
        target.notes = notes
        target.receiptImageData = receiptImageData
        target.vehicle = vehicle

        if odometer > vehicle.currentOdometer {
            vehicle.currentOdometer = odometer
        }
        if hours > vehicle.generatorHours {
            vehicle.generatorHours = hours
        }

        if record == nil && createReminder {
            let months = Int(reminderMonths)
            let distance = Double(reminderDistance.replacingOccurrences(of: ",", with: ""))
            let next = NextDueCalculator.nextDue(
                completedOn: serviceDate,
                completedOdometer: odometer,
                intervalMonths: months,
                intervalDistance: distance
            )
            let reminder = MaintenanceReminder(
                title: trimmed,
                category: category,
                dueDate: next.dueDate,
                dueOdometer: next.dueOdometer,
                intervalMonths: (months ?? 0) > 0 ? months : nil,
                intervalDistance: (distance ?? 0) > 0 ? distance : nil,
                notes: notes,
                vehicle: vehicle
            )
            modelContext.insert(reminder)
            Task { await NotificationService.shared.sync(reminder: reminder) }
        }

        RigLogPersistence.save(modelContext)
        Task { await NotificationService.shared.notifyIfMileageDue(vehicle: vehicle) }
        dismiss()
    }
}
