import SwiftData
import SwiftUI

struct MarkCompletedSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let reminder: MaintenanceReminder

    @State private var completedOn = Date()
    @State private var odometerText = ""
    @State private var createRecord = true
    @State private var costText = ""
    @State private var isDIY = true
    @State private var serviceProvider = ""
    @State private var notes = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Completion") {
                    DatePicker("Completed On", selection: $completedOn, displayedComponents: .date)
                    TextField("Odometer", text: $odometerText)
                        .keyboardType(.decimalPad)
                    if let vehicle = reminder.vehicle {
                        Text("Current reading: \(RigLogFormatters.odometer(vehicle.currentOdometer, unit: vehicle.distanceUnit))")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("Service Log") {
                    Toggle("Create a maintenance record", isOn: $createRecord)
                    if createRecord {
                        TextField("Cost", text: $costText)
                            .keyboardType(.decimalPad)
                        Toggle("DIY", isOn: $isDIY)
                        if !isDIY {
                            TextField("Service Provider", text: $serviceProvider)
                        }
                        TextField("Notes", text: $notes, axis: .vertical)
                            .lineLimit(2...5)
                    }
                }

                Section {
                    Text(advanceDescription)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("Mark Completed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Complete") { complete() }
                }
            }
            .onAppear {
                odometerText = String(format: "%.0f", reminder.vehicle?.currentOdometer ?? 0)
                notes = reminder.notes
            }
        }
    }

    private var advanceDescription: String {
        let months = reminder.intervalMonths.map { "\($0) months" }
        let distance = reminder.intervalDistance.map {
            RigLogFormatters.odometer($0, unit: reminder.vehicle?.distanceUnit ?? .miles)
        }
        switch (months, distance) {
        case (nil, nil):
            return "This one-time reminder will be cleared after completion."
        case (let months?, nil):
            return "The next due date will advance by \(months)."
        case (nil, let distance?):
            return "The next due mileage will advance by \(distance)."
        case (let months?, let distance?):
            return "The next due date will advance by \(months) and mileage by \(distance)."
        }
    }

    private func complete() {
        let odometer = Double(odometerText.replacingOccurrences(of: ",", with: ""))
            ?? reminder.vehicle?.currentOdometer
            ?? 0
        let cost = Double(costText.replacingOccurrences(of: ",", with: "")) ?? 0

        if let vehicle = reminder.vehicle, odometer > vehicle.currentOdometer {
            vehicle.currentOdometer = odometer
        }

        if createRecord, let vehicle = reminder.vehicle {
            let record = MaintenanceRecord(
                title: reminder.title,
                category: reminder.category,
                serviceDate: completedOn,
                odometerAtService: odometer,
                generatorHoursAtService: vehicle.generatorHours,
                cost: cost,
                currencyCode: Locale.current.currency?.identifier ?? "USD",
                isDIY: isDIY,
                serviceProvider: isDIY ? "" : serviceProvider,
                notes: notes,
                vehicle: vehicle
            )
            modelContext.insert(record)
        }

        let next = NextDueCalculator.nextDue(
            completedOn: completedOn,
            completedOdometer: odometer,
            intervalMonths: reminder.intervalMonths,
            intervalDistance: reminder.intervalDistance
        )
        reminder.lastCompletedDate = completedOn
        reminder.lastCompletedOdometer = odometer
        reminder.dueDate = next.dueDate
        reminder.dueOdometer = next.dueOdometer

        if next.dueDate == nil && next.dueOdometer == nil {
            reminder.notificationsEnabled = false
        }

        RigLogPersistence.save(modelContext)
        Task {
            await NotificationService.shared.sync(reminder: reminder)
        }
        dismiss()
    }
}
