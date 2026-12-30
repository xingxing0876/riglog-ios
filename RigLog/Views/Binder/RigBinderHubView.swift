import SwiftData
import SwiftUI

struct RigBinderHubView: View {
    @Environment(StoreManager.self) private var store
    @Query(sort: \Vehicle.createdAt) private var vehicles: [Vehicle]
    @Query(sort: \RigDocument.createdAt, order: .reverse) private var documents: [RigDocument]

    @State private var showPaywall = false

    var body: some View {
        List {
            if !store.isPro {
                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Free Rig Binder includes 3 documents.")
                            .font(.subheadline.weight(.semibold))
                        Text("\(ProAccess.billableDocumentCount(documents)) of \(ProAccess.freeDocumentLimit) used. Upgrade once to keep every policy, manual, and spec sheet offline.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                        Button("See RigLog Pro") { showPaywall = true }
                    }
                    .padding(.vertical, 4)
                }
            }

            if vehicles.isEmpty {
                Section {
                    Text("Add an RV in Garage before storing insurance, roadside, or appliance documents.")
                        .foregroundStyle(.secondary)
                }
            } else {
                ForEach(vehicles, id: \.id) { vehicle in
                    Section(vehicle.name) {
                        NavigationLink {
                            RigBinderView(vehicle: vehicle)
                        } label: {
                            Label("Open Rig Binder", systemImage: "folder.fill")
                        }

                        let vehicleDocuments = documents.filter { $0.vehicle?.id == vehicle.id }
                        if vehicleDocuments.isEmpty {
                            Text("No documents yet.")
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(vehicleDocuments, id: \.id) { document in
                                NavigationLink {
                                    RigDocumentDetailView(document: document)
                                } label: {
                                    RigDocumentRow(document: document)
                                }
                            }
                        }
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Rig Binder")
        .sheet(isPresented: $showPaywall) {
            PaywallView()
        }
    }
}
