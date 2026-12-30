import PhotosUI
import SwiftData
import SwiftUI
import UIKit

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
    @State private var coverPhotoData: Data?
    @State private var coverPickerItem: PhotosPickerItem?
    @State private var showCoverCamera = false
    @State private var showCoverCameraUnavailable = false
    @State private var coverPhotoError: String?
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
                Section("Cover Photo") {
                    if let coverPhotoData, let image = UIImage(data: coverPhotoData) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(maxWidth: .infinity)
                            .frame(height: 140)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .accessibilityLabel("Cover photo")
                    }

                    Button {
                        takeCoverPhotoTapped()
                    } label: {
                        Label("Take Photo", systemImage: "camera")
                    }

                    PhotosPicker(selection: $coverPickerItem, matching: .images, photoLibrary: .shared()) {
                        Label(coverPhotoData == nil ? "Choose from Library" : "Replace from Library", systemImage: "photo.on.rectangle")
                    }
                    .onChange(of: coverPickerItem) { _, newItem in
                        Task { await loadCoverPhoto(newItem) }
                    }

                    if coverPhotoData != nil {
                        Button("Remove", role: .destructive) {
                            coverPhotoData = nil
                            coverPickerItem = nil
                            coverPhotoError = nil
                        }
                    }

                    if let coverPhotoError {
                        Text(coverPhotoError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }
                }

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
            .fullScreenCover(isPresented: $showCoverCamera) {
                CameraPicker(
                    onCapture: { data in
                        coverPhotoData = data
                        coverPickerItem = nil
                        coverPhotoError = nil
                        showCoverCamera = false
                    },
                    onCancel: { showCoverCamera = false }
                )
                .ignoresSafeArea()
            }
            .alert("Camera Unavailable", isPresented: $showCoverCameraUnavailable) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Camera capture requires a physical iPhone. Use Choose from Library to pick a cover photo on Simulator.")
            }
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
            coverPhotoData = vehicle.coverPhotoData
        } else {
            distanceUnit = DistanceUnit(rawValue: defaultDistanceUnit) ?? .miles
        }
    }

    private func takeCoverPhotoTapped() {
        if CameraCaptureSupport.isCameraAvailable {
            showCoverCamera = true
        } else {
            showCoverCameraUnavailable = true
        }
    }

    @MainActor
    private func loadCoverPhoto(_ item: PhotosPickerItem?) async {
        coverPhotoError = nil
        guard let item else { return }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                coverPhotoError = "The selected photo could not be loaded."
                return
            }
            coverPhotoData = ImageCompressor.jpegData(from: data) ?? data
        } catch {
            coverPhotoError = error.localizedDescription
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
        target.coverPhotoData = coverPhotoData

        RigLogPersistence.save(modelContext)
        dismiss()
    }
}
