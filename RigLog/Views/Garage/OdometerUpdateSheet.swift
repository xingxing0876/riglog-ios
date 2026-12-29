import SwiftData
import SwiftUI

struct OdometerUpdateSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let vehicle: Vehicle

    @State private var odometerText = ""
    @State private var generatorHoursText = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Current Readings") {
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
            }
            .navigationTitle("Update Readings")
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
            .onAppear {
                odometerText = String(format: "%.0f", vehicle.currentOdometer)
                generatorHoursText = String(format: "%.1f", vehicle.generatorHours)
            }
        }
    }

    private var canSave: Bool {
        InputValidator.validateOdometer(odometerText).isValid
            && InputValidator.validateGeneratorHours(generatorHoursText).isValid
    }

    private func save() {
        guard canSave,
              let odometer = InputValidator.parseOdometer(odometerText),
              let hours = InputValidator.parseDecimal(generatorHoursText) else {
            return
        }
        vehicle.currentOdometer = Double(odometer)
        vehicle.generatorHours = hours
        RigLogPersistence.save(modelContext)
        Task { await NotificationService.shared.notifyIfMileageDue(vehicle: vehicle) }
        dismiss()
    }
}
