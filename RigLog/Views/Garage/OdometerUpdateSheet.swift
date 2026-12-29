import SwiftData
import SwiftUI

struct OdometerUpdateSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let vehicle: Vehicle

    @State private var odometerText = ""
    @State private var generatorHoursText = ""
    @State private var hasAttemptedSubmit = false
    @State private var odometerTouched = false
    @State private var hoursTouched = false
    @State private var formReady = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Current Readings") {
                    LabeledInputField(
                        label: "Odometer (\(vehicle.distanceUnit.abbreviation))",
                        text: $odometerText,
                        keyboardType: .numberPad
                    )
                    .onChange(of: odometerText) { _, newValue in
                        let sanitized = InputValidator.sanitizeOdometerInput(newValue)
                        if sanitized != newValue {
                            odometerText = sanitized
                        }
                        if formReady { odometerTouched = true }
                    }
                    ValidationMessageText(
                        message: FormValidationDisplay.message(
                            for: InputValidator.validateOdometer(odometerText),
                            value: odometerText,
                            required: true,
                            touched: odometerTouched,
                            submitted: hasAttemptedSubmit
                        )
                    )
                    LabeledInputField(
                        label: "Generator Hours",
                        text: $generatorHoursText,
                        keyboardType: .decimalPad
                    )
                    .onChange(of: generatorHoursText) { _, newValue in
                        let sanitized = InputValidator.sanitizeDecimalInput(newValue, maxFractionDigits: 1)
                        if sanitized != newValue {
                            generatorHoursText = sanitized
                        }
                        if formReady { hoursTouched = true }
                    }
                    ValidationMessageText(
                        message: FormValidationDisplay.message(
                            for: InputValidator.validateGeneratorHours(generatorHoursText),
                            value: generatorHoursText,
                            required: true,
                            touched: hoursTouched,
                            submitted: hasAttemptedSubmit
                        )
                    )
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
            .rigLogKeyboardDismiss()
            .onAppear {
                odometerText = String(format: "%.0f", vehicle.currentOdometer)
                generatorHoursText = String(format: "%.1f", vehicle.generatorHours)
                formReady = true
            }
        }
    }

    private var canSave: Bool {
        InputValidator.validateOdometer(odometerText).isValid
            && InputValidator.validateGeneratorHours(generatorHoursText).isValid
    }

    private func save() {
        hasAttemptedSubmit = true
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
