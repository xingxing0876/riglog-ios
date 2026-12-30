import SwiftData
import SwiftUI

struct LogbookView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store
    @Query(sort: \Vehicle.createdAt) private var vehicles: [Vehicle]
    @Query(sort: \MaintenanceRecord.serviceDate, order: .reverse) private var records: [MaintenanceRecord]

    @State private var searchText = ""
    @State private var selectedCategory: MaintenanceCategory?
    @State private var selectedVehicleID: UUID?
    @State private var showAddRecord = false
    @State private var showTemplates = false
    @State private var showAddVehicle = false
    @State private var showPaywall = false
    @State private var templateVehicle: Vehicle?
    @State private var pendingTemplate: MaintenanceTemplate?
    @State private var showTemplateForm = false

    var body: some View {
        NavigationStack {
            Group {
                if vehicles.isEmpty {
                    EmptyStateView(
                        symbolName: "book.closed",
                        title: "No Service History",
                        message: "Add an RV first, then log oil changes, roof seals, and shop visits.",
                        primaryTitle: "Add Your First RV",
                        primaryAction: { showAddVehicle = true },
                        secondaryTitle: "Load Sample RV",
                        secondaryAction: loadSample
                    )
                } else {
                    logbookList
                }
            }
            .navigationTitle("Logbook")
            .searchable(text: $searchText, prompt: "Search tasks, shops, notes")
            .toolbar {
                if !vehicles.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button("Log Service", systemImage: "plus") { showAddRecord = true }
                            Button("Quick Templates", systemImage: "square.grid.2x2") { showTemplates = true }
                        } label: {
                            Image(systemName: "plus")
                        }
                    }
                }
            }
            .sheet(isPresented: $showAddRecord) {
                if let vehicle = selectedVehicle ?? vehicles.first {
                    MaintenanceRecordFormView(vehicle: vehicle)
                }
            }
            .sheet(isPresented: $showTemplates) {
                QuickTemplatesView(vehicles: vehicles, preselectedVehicle: selectedVehicle ?? vehicles.first) { vehicle, template in
                    templateVehicle = vehicle
                    pendingTemplate = template
                    showTemplates = false
                    showTemplateForm = true
                }
            }
            .sheet(isPresented: $showTemplateForm) {
                if let vehicle = templateVehicle ?? vehicles.first {
                    MaintenanceRecordFormView(vehicle: vehicle, template: pendingTemplate)
                }
            }
            .sheet(isPresented: $showAddVehicle) {
                VehicleFormView()
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
        }
    }

    private var selectedVehicle: Vehicle? {
        vehicles.first(where: { $0.id == selectedVehicleID })
    }

    private var filteredRecords: [MaintenanceRecord] {
        records.filter { record in
            if let selectedVehicleID, record.vehicle?.id != selectedVehicleID {
                return false
            }
            if let selectedCategory, record.category != selectedCategory {
                return false
            }
            let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
            guard !query.isEmpty else { return true }
            let haystack = [
                record.title,
                record.notes,
                record.serviceProvider,
                record.category.rawValue,
                record.vehicle?.name ?? ""
            ].joined(separator: " ").localizedLowercase
            return haystack.contains(query.localizedLowercase)
        }
    }

    private var logbookList: some View {
        List {
            Section {
                SpendingSummaryCard(summary: SpendingSummaryCalculator.summarize(records: filteredRecords.isEmpty && searchText.isEmpty && selectedCategory == nil ? records : filteredRecords))
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        filterChip(title: "All Categories", selected: selectedCategory == nil) {
                            selectedCategory = nil
                        }
                        ForEach(MaintenanceCategory.allCases) { category in
                            filterChip(title: category.rawValue, selected: selectedCategory == category) {
                                selectedCategory = category
                            }
                        }
                    }
                    .padding(.vertical, 4)
                }
                .listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))

                if vehicles.count > 1 {
                    Picker("RV", selection: $selectedVehicleID) {
                        Text("All RVs").tag(Optional<UUID>.none)
                        ForEach(vehicles, id: \.id) { vehicle in
                            Text(vehicle.name).tag(Optional(vehicle.id))
                        }
                    }
                }
            }

            Section("Quick Templates") {
                Button("Browse RV Templates", systemImage: "square.grid.2x2") {
                    showTemplates = true
                }
            }

            Section("Service History") {
                if filteredRecords.isEmpty {
                    Text("No records match this search or filter.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(filteredRecords, id: \.id) { record in
                        NavigationLink {
                            MaintenanceRecordDetailView(record: record)
                        } label: {
                            LogbookRow(record: record)
                        }
                    }
                    .onDelete(perform: delete)
                }
            }
        }
        .listStyle(.insetGrouped)
    }

    private func filterChip(title: String, selected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.caption.weight(.semibold))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(selected ? RigLogTheme.accent.opacity(0.18) : Color(.tertiarySystemFill), in: Capsule())
                .foregroundStyle(selected ? RigLogTheme.accent : .primary)
        }
        .buttonStyle(.plain)
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(filteredRecords[index])
        }
        RigLogPersistence.save(modelContext)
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

struct LogbookRow: View {
    let record: MaintenanceRecord

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: record.category.symbolName)
                .foregroundStyle(RigLogTheme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Text(record.title)
                    .font(.headline)
                Text("\(record.vehicle?.name ?? "RV") · \(record.category.rawValue)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(RigLogFormatters.mediumDate.string(from: record.serviceDate))
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            VStack(alignment: .trailing, spacing: 4) {
                Text(RigLogFormatters.currency(record.cost, code: record.currencyCode))
                    .font(.subheadline.weight(.semibold))
                Text(record.isDIY ? "DIY" : "Shop")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(.vertical, 2)
    }
}
