import SwiftData
import SwiftUI

struct ReminderFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let vehicle: Vehicle
    var reminder: MaintenanceReminder?

    @State private var title = ""
    @State private var category: MaintenanceCategory = .other
    @State private var hasDueDate = true
    @State private var dueDate = Calendar.current.date(byAdding: .month, value: 3, to: Date()) ?? Date()
    @State private var hasDueOdometer = false
    @State private var dueOdometer = ""
    @State private var intervalMonths = ""
    @State private var intervalDistance = ""
    @State private var notificationsEnabled = true
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Reminder") {
                    TextField("Title", text: $title)
                    ValidationMessageText(message: InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxServiceTitleLength).message)
                    Picker("Category", selection: $category) {
                        ForEach(MaintenanceCategory.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                }

                Section("Next Due") {
                    Toggle("Due Date", isOn: $hasDueDate)
                    if hasDueDate {
                        DatePicker("Date", selection: $dueDate, displayedComponents: .date)
                    }
                    Toggle("Due Mileage", isOn: $hasDueOdometer)
                    if hasDueOdometer {
                        TextField("Odometer (\(vehicle.distanceUnit.abbreviation))", text: $dueOdometer)
                            .keyboardType(.numberPad)
                            .onChange(of: dueOdometer) { _, newValue in
                                let sanitized = InputValidator.sanitizeOdometerInput(newValue)
                                if sanitized != newValue {
                                    dueOdometer = sanitized
                                }
                            }
                        ValidationMessageText(message: InputValidator.validateOdometer(dueOdometer, fieldName: "Due mileage").message)
                    }
                    ValidationMessageText(
                        message: InputValidator.validateDueSchedule(
                            hasDueDate: hasDueDate,
                            hasDueOdometer: hasDueOdometer,
                            dueOdometerText: dueOdometer
                        ).message
                    )
                }

                Section("Repeat Interval") {
                    TextField("Months", text: $intervalMonths)
                        .keyboardType(.numberPad)
                    ValidationMessageText(message: InputValidator.validateRepeatMonths(intervalMonths).message)
                    TextField("Distance (\(vehicle.distanceUnit.abbreviation))", text: $intervalDistance)
                        .keyboardType(.decimalPad)
                    ValidationMessageText(message: InputValidator.validateRepeatMileage(intervalDistance).message)
                    Text("Leave an interval blank for a one-time reminder. Completing a repeating reminder advances the next due date and/or mileage.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Notifications") {
                    Toggle("Remind me", isOn: $notificationsEnabled)
                    Text("RigLog asks for notification permission when you save a reminder with alerts enabled.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Notes") {
                    TextField("Optional notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                    ValidationMessageText(message: InputValidator.validateNotes(notes).message)
                }
            }
            .navigationTitle(reminder == nil ? "New Reminder" : "Edit Reminder")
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
        InputValidator.firstInvalid([
            InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxServiceTitleLength),
            InputValidator.validateDueSchedule(hasDueDate: hasDueDate, hasDueOdometer: hasDueOdometer, dueOdometerText: dueOdometer),
            InputValidator.validateRepeatMonths(intervalMonths),
            InputValidator.validateRepeatMileage(intervalDistance),
            InputValidator.validateNotes(notes)
        ]).isValid
    }

    private func populate() {
        if let reminder {
            title = reminder.title
            category = reminder.category
            hasDueDate = reminder.dueDate != nil
            dueDate = reminder.dueDate ?? dueDate
            hasDueOdometer = reminder.dueOdometer != nil
            dueOdometer = reminder.dueOdometer.map { String(format: "%.0f", $0) } ?? ""
            intervalMonths = reminder.intervalMonths.map(String.init) ?? ""
            intervalDistance = reminder.intervalDistance.map { String(format: "%.0f", $0) } ?? ""
            notificationsEnabled = reminder.notificationsEnabled
            notes = reminder.notes
        } else {
            let suggested = min(InputValidator.maxOdometer, Int(vehicle.currentOdometer.rounded()) + 5000)
            dueOdometer = String(max(0, suggested))
        }
    }

    private func save() {
        guard canSave else { return }

        let trimmed = InputValidator.trimmed(title)
        let parsedOdometer = InputValidator.parseOdometer(dueOdometer).map(Double.init)
        let months = InputValidator.parsedRepeatMonths(intervalMonths)
        let distance = InputValidator.parsedRepeatMileage(intervalDistance)

        let target = reminder ?? MaintenanceReminder(title: trimmed, vehicle: vehicle)
        if reminder == nil {
            modelContext.insert(target)
        }
        target.title = trimmed
        target.category = category
        target.dueDate = hasDueDate ? dueDate : nil
        target.dueOdometer = hasDueOdometer ? parsedOdometer : nil
        target.intervalMonths = months
        target.intervalDistance = distance
        target.notificationsEnabled = notificationsEnabled
        target.notes = notes
        target.vehicle = vehicle

        RigLogPersistence.save(modelContext)
        Task {
            if notificationsEnabled {
                await NotificationService.shared.requestAuthorizationIfNeeded()
            }
            await NotificationService.shared.sync(reminder: target)
        }
        dismiss()
    }
}
