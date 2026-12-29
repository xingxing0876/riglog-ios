import SwiftData
import SwiftUI

struct VehicleFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @AppStorage("defaultDistanceUnit") private var defaultDistanceUnit = DistanceUnit.miles.rawValue

    var vehicle: Vehicle?

    @State private var name = ""
    @State private var rvType: RVType = .classC
    @State private var year = Calendar.current.component(.year, from: Date())
    @State private var make = ""
    @State private var model = ""
    @State private var vin = ""
    @State private var licensePlate = ""
    @State private var odometerText = "0"
    @State private var distanceUnit: DistanceUnit = .miles
    @State private var generatorHoursText = "0"
    @State private var notes = ""
    @State private var hasAttemptedSubmit = false
    @State private var nameTouched = false
    @State private var odometerTouched = false
    @State private var hoursTouched = false
    @State private var formReady = false

    private var yearRange: [Int] {
        Array((InputValidator.minYear...InputValidator.maxYear()).reversed())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("RV Name", text: $name)
                        .onChange(of: name) { _, _ in
                            if formReady { nameTouched = true }
                        }
                    ValidationMessageText(
                        message: FormValidationDisplay.message(
                            for: InputValidator.validateRequiredTitle(name, maxLength: InputValidator.maxNameLength, fieldName: "Name"),
                            value: name,
                            required: true,
                            touched: nameTouched,
                            submitted: hasAttemptedSubmit
                        )
                    )
                    Picker("Type", selection: $rvType) {
                        ForEach(RVType.allCases) { type in
                            Label(type.rawValue, systemImage: type.symbolName).tag(type)
                        }
                    }
                    LabeledContent("Year") {
                        Picker("Year", selection: $year) {
                            ForEach(yearRange, id: \.self) { value in
                                Text(String(value)).tag(value)
                            }
                        }
                        .labelsHidden()
                    }
                    ValidationMessageText(message: InputValidator.validateYear(year).message)
                    TextField("Make", text: $make)
                    ValidationMessageText(message: InputValidator.validateOptionalText(make, maxLength: InputValidator.maxMakeModelLength, fieldName: "Make").message)
                    TextField("Model", text: $model)
                    ValidationMessageText(message: InputValidator.validateOptionalText(model, maxLength: InputValidator.maxMakeModelLength, fieldName: "Model").message)
                }

                Section("Registration") {
                    TextField("VIN", text: $vin)
                        .textInputAutocapitalization(.characters)
                        .onChange(of: vin) { _, newValue in
                            let normalized = InputValidator.normalizeVIN(newValue)
                            if normalized != newValue {
                                vin = normalized
                            }
                        }
                    ValidationMessageText(message: InputValidator.vinHint(for: vin), isHint: true)
                    TextField("License Plate", text: $licensePlate)
                        .textInputAutocapitalization(.characters)
                        .onChange(of: licensePlate) { _, newValue in
                            let normalized = InputValidator.normalizeLicensePlate(newValue)
                            if normalized != newValue {
                                licensePlate = normalized
                            }
                        }
                    ValidationMessageText(message: InputValidator.validateLicensePlate(licensePlate).message)
                }

                Section("Readings") {
                    Picker("Distance Unit", selection: $distanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                    LabeledInputField(
                        label: "Odometer (\(distanceUnit.abbreviation))",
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

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                    ValidationMessageText(message: InputValidator.validateNotes(notes).message)
                }
            }
            .navigationTitle(vehicle == nil ? "Add RV" : "Edit RV")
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
            InputValidator.validateRequiredTitle(name, maxLength: InputValidator.maxNameLength, fieldName: "Name"),
            InputValidator.validateYear(year),
            InputValidator.validateOptionalText(make, maxLength: InputValidator.maxMakeModelLength, fieldName: "Make"),
            InputValidator.validateOptionalText(model, maxLength: InputValidator.maxMakeModelLength, fieldName: "Model"),
            InputValidator.validateVIN(vin),
            InputValidator.validateLicensePlate(licensePlate),
            InputValidator.validateOdometer(odometerText),
            InputValidator.validateGeneratorHours(generatorHoursText),
            InputValidator.validateNotes(notes)
        ]).isValid
    }

    private func populate() {
        if let vehicle {
            name = vehicle.name
            rvType = vehicle.rvType
            year = vehicle.year
            make = vehicle.make
            model = vehicle.model
            vin = InputValidator.normalizeVIN(vehicle.vin)
            licensePlate = InputValidator.normalizeLicensePlate(vehicle.licensePlate)
            odometerText = String(format: "%.0f", vehicle.currentOdometer)
            distanceUnit = vehicle.distanceUnit
            generatorHoursText = String(format: "%.1f", vehicle.generatorHours)
            notes = vehicle.notes
        } else {
            distanceUnit = DistanceUnit(rawValue: defaultDistanceUnit) ?? .miles
        }
    }

    private func save() {
        hasAttemptedSubmit = true
        guard canSave, let odometer = InputValidator.parseOdometer(odometerText),
              let hours = InputValidator.parseDecimal(generatorHoursText) else {
            return
        }

        let trimmed = InputValidator.trimmed(name)
        let target = vehicle ?? Vehicle(name: trimmed)
        if vehicle == nil {
            modelContext.insert(target)
        }
        target.name = trimmed
        target.rvType = rvType
        target.year = year
        target.make = InputValidator.trimmed(make)
        target.model = InputValidator.trimmed(model)
        target.vin = InputValidator.normalizeVIN(vin)
        target.licensePlate = InputValidator.normalizeLicensePlate(licensePlate)
        target.currentOdometer = Double(odometer)
        target.distanceUnit = distanceUnit
        target.generatorHours = hours
        target.notes = notes

        RigLogPersistence.save(modelContext)
        dismiss()
    }
}
