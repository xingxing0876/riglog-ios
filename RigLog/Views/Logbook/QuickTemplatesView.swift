import SwiftUI

struct QuickTemplatesView: View {
    @Environment(\.dismiss) private var dismiss
    let vehicles: [Vehicle]
    var preselectedVehicle: Vehicle?
    var onSelect: (Vehicle, MaintenanceTemplate) -> Void

    @State private var selectedVehicleID: UUID?

    var body: some View {
        NavigationStack {
            List {
                if vehicles.count > 1 {
                    Picker("RV", selection: $selectedVehicleID) {
                        ForEach(vehicles, id: \.id) { vehicle in
                            Text(vehicle.name).tag(Optional(vehicle.id))
                        }
                    }
                }

                ForEach(MaintenanceTemplate.all) { template in
                    Button {
                        if let vehicle = resolvedVehicle {
                            onSelect(vehicle, template)
                        }
                    } label: {
                        HStack(alignment: .top, spacing: 12) {
                            Image(systemName: template.category.symbolName)
                                .foregroundStyle(RigLogTheme.accent)
                                .frame(width: 24)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(template.title)
                                    .font(.headline)
                                    .foregroundStyle(.primary)
                                Text(template.category.rawValue)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                Text(template.notes)
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                    .lineLimit(2)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
            .navigationTitle("RV Templates")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onAppear {
                selectedVehicleID = preselectedVehicle?.id ?? vehicles.first?.id
            }
        }
    }

    private var resolvedVehicle: Vehicle? {
        vehicles.first(where: { $0.id == selectedVehicleID }) ?? vehicles.first
    }
}
