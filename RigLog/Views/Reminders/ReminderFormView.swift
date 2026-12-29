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
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Reminder") {
                    TextField("Title", text: $title)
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
                            .keyboardType(.decimalPad)
                    }
                }

                Section("Repeat Interval") {
                    TextField("Months", text: $intervalMonths)
                        .keyboardType(.numberPad)
                    TextField("Distance (\(vehicle.distanceUnit.abbreviation))", text: $intervalDistance)
                        .keyboardType(.decimalPad)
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
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage)
                            .foregroundStyle(.red)
                    }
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
            .onAppear(perform: populate)
        }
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
            dueOdometer = String(format: "%.0f", vehicle.currentOdometer + 5000)
        }
    }

    private func save() {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = "Enter a reminder title."
            return
        }
        guard hasDueDate || hasDueOdometer else {
            validationMessage = "Set a due date, a due mileage, or both."
            return
        }

        let parsedOdometer = Double(dueOdometer.replacingOccurrences(of: ",", with: ""))
        if hasDueOdometer && parsedOdometer == nil {
            validationMessage = "Enter a valid due mileage."
            return
        }

        let months = Int(intervalMonths)
        let distance = Double(intervalDistance.replacingOccurrences(of: ",", with: ""))

        let target = reminder ?? MaintenanceReminder(title: trimmed, vehicle: vehicle)
        if reminder == nil {
            modelContext.insert(target)
        }
        target.title = trimmed
        target.category = category
        target.dueDate = hasDueDate ? dueDate : nil
        target.dueOdometer = hasDueOdometer ? parsedOdometer : nil
        target.intervalMonths = (months ?? 0) > 0 ? months : nil
        target.intervalDistance = (distance ?? 0) > 0 ? distance : nil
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
