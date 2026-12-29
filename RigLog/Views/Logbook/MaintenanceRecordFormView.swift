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
    @State private var createReminder = false
    @State private var reminderMonths = ""
    @State private var reminderDistance = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Service") {
                    TextField("Title", text: $title)
                    ValidationMessageText(message: InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxServiceTitleLength).message)
                    Picker("Category", selection: $category) {
                        ForEach(MaintenanceCategory.allCases) { item in
                            Label(item.rawValue, systemImage: item.symbolName).tag(item)
                        }
                    }
                    DatePicker("Date", selection: $serviceDate, in: ...Date(), displayedComponents: .date)
                    ValidationMessageText(message: InputValidator.validateServiceDate(serviceDate).message)
                    TextField("Odometer (\(vehicle.distanceUnit.abbreviation))", text: $odometerText)
                        .keyboardType(.numberPad)
                        .onChange(of: odometerText) { _, newValue in
                            let sanitized = InputValidator.sanitizeOdometerInput(newValue)
                            if sanitized != newValue {
                                odometerText = sanitized
                            }
                        }
                    ValidationMessageText(message: InputValidator.validateOdometer(odometerText).message)
                    TextField("Generator Hours", text: $generatorHoursText)
                        .keyboardType(.decimalPad)
                        .onChange(of: generatorHoursText) { _, newValue in
                            let sanitized = InputValidator.sanitizeDecimalInput(newValue, maxFractionDigits: 1)
                            if sanitized != newValue {
                                generatorHoursText = sanitized
                            }
                        }
                    ValidationMessageText(message: InputValidator.validateGeneratorHours(generatorHoursText).message)
                }

                Section("Cost") {
                    TextField("Cost", text: $costText)
                        .keyboardType(.decimalPad)
                        .onChange(of: costText) { _, newValue in
                            let sanitized = InputValidator.sanitizeDecimalInput(newValue, maxFractionDigits: 2)
                            if sanitized != newValue {
                                costText = sanitized
                            }
                        }
                    ValidationMessageText(message: InputValidator.validateCost(costText).message)
                    TextField("Currency", text: $currencyCode)
                        .textInputAutocapitalization(.characters)
                    Toggle("DIY", isOn: $isDIY)
                    if !isDIY {
                        TextField("Service Provider", text: $serviceProvider)
                        ValidationMessageText(message: InputValidator.validateOptionalText(serviceProvider, maxLength: InputValidator.maxServiceProviderLength, fieldName: "Service provider").message)
                    }
                }

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...8)
                    ValidationMessageText(message: InputValidator.validateNotes(notes).message)
                }

                PhotoAttachmentSection(imageData: $receiptImageData)

                if record == nil {
                    Section("Follow-up Reminder") {
                        Toggle("Create a reminder after saving", isOn: $createReminder)
                        if createReminder {
                            TextField("Repeat months", text: $reminderMonths)
                                .keyboardType(.numberPad)
                            ValidationMessageText(message: InputValidator.validateRepeatMonths(reminderMonths).message)
                            TextField("Repeat distance (\(vehicle.distanceUnit.abbreviation))", text: $reminderDistance)
                                .keyboardType(.decimalPad)
                            ValidationMessageText(message: InputValidator.validateRepeatMileage(reminderDistance).message)
                            if InputValidator.trimmed(reminderMonths).isEmpty && InputValidator.trimmed(reminderDistance).isEmpty {
                                ValidationMessageText(message: "Set a repeat interval in months, mileage, or both.")
                            }
                        }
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
                        .disabled(!canSave)
                }
            }
            .onAppear(perform: populate)
        }
    }

    private var canSave: Bool {
        var outcomes = [
            InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxServiceTitleLength),
            InputValidator.validateServiceDate(serviceDate),
            InputValidator.validateOdometer(odometerText),
            InputValidator.validateGeneratorHours(generatorHoursText),
            InputValidator.validateCost(costText),
            InputValidator.validateNotes(notes)
        ]
        if !isDIY {
            outcomes.append(InputValidator.validateOptionalText(serviceProvider, maxLength: InputValidator.maxServiceProviderLength, fieldName: "Service provider"))
        }
        if record == nil && createReminder {
            outcomes.append(InputValidator.validateRepeatMonths(reminderMonths))
            outcomes.append(InputValidator.validateRepeatMileage(reminderDistance))
            if InputValidator.trimmed(reminderMonths).isEmpty && InputValidator.trimmed(reminderDistance).isEmpty {
                outcomes.append(.invalid("Set a repeat interval in months, mileage, or both."))
            }
        }
        return InputValidator.firstInvalid(outcomes).isValid
    }

    private func populate() {
        if let record {
            title = record.title
            category = record.category
            serviceDate = min(record.serviceDate, Date())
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
        guard canSave,
              let odometerValue = InputValidator.parseOdometer(odometerText),
              let hours = InputValidator.parseDecimal(generatorHoursText) else {
            return
        }

        let trimmed = InputValidator.trimmed(title)
        let odometer = Double(odometerValue)
        let cost = InputValidator.parsedCost(costText)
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
        target.serviceProvider = isDIY ? "" : InputValidator.trimmed(serviceProvider)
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
            let months = InputValidator.parsedRepeatMonths(reminderMonths)
            let distance = InputValidator.parsedRepeatMileage(reminderDistance)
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
                intervalMonths: months,
                intervalDistance: distance,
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
