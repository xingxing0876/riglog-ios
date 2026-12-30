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
    @State private var hasAttemptedSubmit = false
    @State private var titleTouched = false
    @State private var dueOdometerTouched = false
    @State private var scheduleTouched = false
    @State private var formReady = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Reminder") {
                    TextField("Title", text: $title)
                        .onChange(of: title) { _, _ in
                            if formReady { titleTouched = true }
                        }
                    ValidationMessageText(
                        message: FormValidationDisplay.message(
                            for: InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxServiceTitleLength),
                            value: title,
                            required: true,
                            touched: titleTouched,
                            submitted: hasAttemptedSubmit
                        )
                    )
                    Picker("Category", selection: $category) {
                        ForEach(MaintenanceCategory.allCases) { item in
                            Text(item.rawValue).tag(item)
                        }
                    }
                }

                Section("Next Due") {
                    Toggle("Due Date", isOn: $hasDueDate)
                        .onChange(of: hasDueDate) { _, _ in
                            if formReady { scheduleTouched = true }
                        }
                    if hasDueDate {
                        DatePicker("Date", selection: $dueDate, displayedComponents: .date)
                    }
                    Toggle("Due Mileage", isOn: $hasDueOdometer)
                        .onChange(of: hasDueOdometer) { _, _ in
                            if formReady { scheduleTouched = true }
                        }
                    if hasDueOdometer {
                        LabeledInputField(
                            label: "Due Odometer (\(vehicle.distanceUnit.abbreviation))",
                            text: $dueOdometer,
                            keyboardType: .numberPad
                        )
                        .onChange(of: dueOdometer) { _, newValue in
                            let sanitized = InputValidator.sanitizeOdometerInput(newValue)
                            if sanitized != newValue {
                                dueOdometer = sanitized
                            }
                            if formReady { dueOdometerTouched = true }
                        }
                        ValidationMessageText(
                            message: FormValidationDisplay.message(
                                for: InputValidator.validateOdometer(dueOdometer, fieldName: "Due mileage"),
                                value: dueOdometer,
                                required: true,
                                touched: dueOdometerTouched,
                                submitted: hasAttemptedSubmit
                            )
                        )
                    }
                    ValidationMessageText(
                        message: FormValidationDisplay.message(
                            for: InputValidator.validateDueSchedule(
                                hasDueDate: hasDueDate,
                                hasDueOdometer: hasDueOdometer,
                                dueOdometerText: dueOdometer
                            ),
                            submitted: hasAttemptedSubmit,
                            touched: scheduleTouched && !hasDueDate && !hasDueOdometer
                        )
                    )
                }

                Section("Repeat Interval") {
                    LabeledInputField(
                        label: "Repeat Every (months)",
                        text: $intervalMonths,
                        keyboardType: .numberPad
                    )
                    ValidationMessageText(message: InputValidator.validateRepeatMonths(intervalMonths).message)
                    LabeledInputField(
                        label: "Repeat Every (\(vehicle.distanceUnit.abbreviation))",
                        text: $intervalDistance,
                        keyboardType: .decimalPad
                    )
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
                }
            }
            .rigLogKeyboardDismiss()
            .onAppear {
                populate()
                formReady = true
            }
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
        hasAttemptedSubmit = true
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
