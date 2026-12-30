import SwiftData
import SwiftUI

struct GarageView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store
    @Query(sort: \Vehicle.createdAt) private var vehicles: [Vehicle]

    @State private var showAddVehicle = false
    @State private var showPaywall = false
    @State private var pdfVehicle: Vehicle?

    var body: some View {
        NavigationStack {
            Group {
                if vehicles.isEmpty {
                    EmptyStateView(
                        symbolName: "bus",
                        title: "Your Garage is Empty",
                        message: "Add the RV you travel in. Free accounts include one RV; RigLog Pro unlocks the rest of the fleet.",
                        primaryTitle: "Add Your First RV",
                        primaryAction: { showAddVehicle = true },
                        secondaryTitle: "Load Sample RV",
                        secondaryAction: loadSample
                    )
                } else {
                    List {
                        if !store.isPro {
                            Section {
                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Free garage includes 1 RV and 3 Rig Binder documents.")
                                        .font(.subheadline.weight(.semibold))
                                    Text("Upgrade once to keep every coach, trailer, and document in RigLog.")
                                        .font(.footnote)
                                        .foregroundStyle(.secondary)
                                    Button("See RigLog Pro") { showPaywall = true }
                                }
                                .padding(.vertical, 4)
                            }
                        }

                        Section("RVs") {
                            ForEach(vehicles, id: \.id) { vehicle in
                                NavigationLink {
                                    VehicleDetailView(vehicle: vehicle)
                                } label: {
                                    GarageRow(vehicle: vehicle)
                                }
                                .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                    Button("PDF") { pdfVehicle = vehicle }
                                        .tint(RigLogTheme.accent)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                }
            }
            .navigationTitle("Garage")
            .toolbar {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        addVehicleTapped()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel("Add RV")
                }
            }
            .sheet(isPresented: $showAddVehicle) {
                VehicleFormView()
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .sheet(item: $pdfVehicle) { vehicle in
                PDFPreviewView(vehicle: vehicle)
            }
        }
    }

    private func addVehicleTapped() {
        if ProAccess.requiresPaywallToAddVehicle(currentCount: ProAccess.billableVehicleCount(vehicles), isPro: store.isPro) {
            showPaywall = true
        } else {
            showAddVehicle = true
        }
    }

    private func loadSample() {
        SampleDataLoader.loadIfAllowed(
            vehicles: vehicles,
            isPro: store.isPro,
            context: modelContext,
            showPaywall: { showPaywall = true }
        )
    }
}

struct GarageRow: View {
    let vehicle: Vehicle

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: vehicle.rvType.symbolName)
                .font(.title2)
                .foregroundStyle(RigLogTheme.accent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text(vehicle.name)
                        .font(.headline)
                    if vehicle.isSampleVehicle {
                        Text("Sample")
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 2)
                            .background(RigLogTheme.sand, in: Capsule())
                            .foregroundStyle(RigLogTheme.forest)
                    }
                }
                Text(vehicle.yearMakeModel)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Text("\(vehicle.rvType.rawValue) · \(RigLogFormatters.odometer(vehicle.currentOdometer, unit: vehicle.distanceUnit))")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
