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
    @State private var validationMessage: String?

    private var yearRange: [Int] {
        let current = Calendar.current.component(.year, from: Date())
        return Array((1980...(current + 1)).reversed())
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Identity") {
                    TextField("RV Name", text: $name)
                    Picker("Type", selection: $rvType) {
                        ForEach(RVType.allCases) { type in
                            Label(type.rawValue, systemImage: type.symbolName).tag(type)
                        }
                    }
                    Picker("Year", selection: $year) {
                        ForEach(yearRange, id: \.self) { value in
                            Text(String(value)).tag(value)
                        }
                    }
                    TextField("Make", text: $make)
                    TextField("Model", text: $model)
                }

                Section("Registration") {
                    TextField("VIN", text: $vin)
                        .textInputAutocapitalization(.characters)
                    TextField("License Plate", text: $licensePlate)
                        .textInputAutocapitalization(.characters)
                }

                Section("Readings") {
                    Picker("Distance Unit", selection: $distanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.displayName).tag(unit)
                        }
                    }
                    TextField("Current Odometer", text: $odometerText)
                        .keyboardType(.decimalPad)
                    TextField("Generator Hours", text: $generatorHoursText)
                        .keyboardType(.decimalPad)
                }

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }

                if let validationMessage {
                    Section {
                        Text(validationMessage).foregroundStyle(.red)
                    }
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
            .onAppear(perform: populate)
        }
    }

    private func populate() {
        if let vehicle {
            name = vehicle.name
            rvType = vehicle.rvType
            year = vehicle.year
            make = vehicle.make
            model = vehicle.model
            vin = vehicle.vin
            licensePlate = vehicle.licensePlate
            odometerText = String(format: "%.0f", vehicle.currentOdometer)
            distanceUnit = vehicle.distanceUnit
            generatorHoursText = String(format: "%.1f", vehicle.generatorHours)
            notes = vehicle.notes
        } else {
            distanceUnit = DistanceUnit(rawValue: defaultDistanceUnit) ?? .miles
        }
    }

    private func save() {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            validationMessage = "Enter a name for this RV."
            return
        }
        let odometer = Double(odometerText.replacingOccurrences(of: ",", with: "")) ?? 0
        let hours = Double(generatorHoursText.replacingOccurrences(of: ",", with: "")) ?? 0

        let target = vehicle ?? Vehicle(name: trimmed)
        if vehicle == nil {
            modelContext.insert(target)
        }
        target.name = trimmed
        target.rvType = rvType
        target.year = year
        target.make = make
        target.model = model
        target.vin = vin.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        target.licensePlate = licensePlate.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        target.currentOdometer = odometer
        target.distanceUnit = distanceUnit
        target.generatorHours = hours
        target.notes = notes

        RigLogPersistence.save(modelContext)
        dismiss()
    }
}
