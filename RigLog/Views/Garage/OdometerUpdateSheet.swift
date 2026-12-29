import SwiftData
import SwiftUI

struct OdometerUpdateSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let vehicle: Vehicle

    @State private var odometerText = ""
    @State private var generatorHoursText = ""
    @State private var validationMessage: String?

    var body: some View {
        NavigationStack {
            Form {
                Section("Current Readings") {
                    TextField("Odometer (\(vehicle.distanceUnit.abbreviation))", text: $odometerText)
                        .keyboardType(.decimalPad)
                    TextField("Generator Hours", text: $generatorHoursText)
                        .keyboardType(.decimalPad)
                }
                if let validationMessage {
                    Section {
                        Text(validationMessage).foregroundStyle(.red)
                    }
                }
            }
            .navigationTitle("Update Readings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .onAppear {
                odometerText = String(format: "%.0f", vehicle.currentOdometer)
                generatorHoursText = String(format: "%.1f", vehicle.generatorHours)
            }
        }
    }

    private func save() {
        guard let odometer = Double(odometerText.replacingOccurrences(of: ",", with: "")), odometer >= 0 else {
            validationMessage = "Enter a valid odometer reading."
            return
        }
        guard let hours = Double(generatorHoursText.replacingOccurrences(of: ",", with: "")), hours >= 0 else {
            validationMessage = "Enter valid generator hours."
            return
        }
        vehicle.currentOdometer = odometer
        vehicle.generatorHours = hours
        RigLogPersistence.save(modelContext)
        Task { await NotificationService.shared.notifyIfMileageDue(vehicle: vehicle) }
        dismiss()
    }
}
