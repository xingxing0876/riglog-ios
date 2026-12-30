import SwiftData
import SwiftUI

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store
    @Query(sort: \Vehicle.createdAt) private var vehicles: [Vehicle]
    @Query(sort: \MaintenanceReminder.createdAt) private var reminders: [MaintenanceReminder]
    @Query(sort: \MaintenanceRecord.serviceDate, order: .reverse) private var records: [MaintenanceRecord]
    @Query(sort: \RigDocument.createdAt, order: .reverse) private var documents: [RigDocument]
    @Query(sort: \TripChecklist.sortOrder) private var checklists: [TripChecklist]

    @State private var showAddRecord = false
    @State private var showAddReminder = false
    @State private var showAddVehicle = false
    @State private var showPaywall = false
    @State private var completingReminder: MaintenanceReminder?
    @State private var selectedVehicleForRecord: Vehicle?
    @State private var selectedVehicleForReminder: Vehicle?
    @State private var showRemoveSampleConfirm = false
    @State private var featuredVehicleID: UUID?
    @State private var showOdometer = false

    var body: some View {
        NavigationStack {
            Group {
                if vehicles.isEmpty {
                    EmptyStateView(
                        symbolName: "bus.fill",
                        title: "Welcome to RigLog",
                        message: "Add your RV to track service, reminders, and a resale-ready maintenance history.",
                        primaryTitle: "Add Your First RV",
                        primaryAction: { showAddVehicle = true },
                        secondaryTitle: "Load Sample RV",
                        secondaryAction: loadSample
                    )
                } else {
                    dashboardList
                }
            }
            .navigationTitle("Dashboard")
            .toolbar {
                if !vehicles.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Menu {
                            Button("Log Service", systemImage: "plus.circle") { startAddRecord() }
                            Button("Add Reminder", systemImage: "bell.badge") { startAddReminder() }
                        } label: {
                            Image(systemName: "plus")
                        }
                        .accessibilityLabel("Quick add")
                    }
                }
            }
            .sheet(isPresented: $showAddVehicle) {
                VehicleFormView()
            }
            .sheet(isPresented: $showAddRecord) {
                if let vehicle = selectedVehicleForRecord ?? vehicles.first {
                    MaintenanceRecordFormView(vehicle: vehicle)
                }
            }
            .sheet(isPresented: $showAddReminder) {
                if let vehicle = selectedVehicleForReminder ?? vehicles.first {
                    ReminderFormView(vehicle: vehicle)
                }
            }
            .sheet(item: $completingReminder) { reminder in
                MarkCompletedSheet(reminder: reminder)
            }
            .sheet(isPresented: $showOdometer) {
                if let vehicle = featuredVehicle {
                    OdometerUpdateSheet(vehicle: vehicle)
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .onAppear {
                if featuredVehicleID == nil {
                    featuredVehicleID = vehicles.first?.id
                }
            }
            .onChange(of: vehicles.map(\.id)) { _, ids in
                if let featuredVehicleID, ids.contains(featuredVehicleID) { return }
                self.featuredVehicleID = ids.first
            }
            .confirmationDialog("Remove the sample RV?", isPresented: $showRemoveSampleConfirm, titleVisibility: .visible) {
                Button("Remove Sample RV", role: .destructive) { removeSample() }
            } message: {
                Text("This deletes the sample RV and its sample service history, reminders, and documents. Your own RVs and checklists stay.")
            }
        }
    }

    private var sampleModeBanner: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label("Sample RV Mode", systemImage: "sparkles")
                .font(.headline)
            Text("You’re exploring RigLog with a sample Class B van. Add your own RV whenever you’re ready, or remove the sample data.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            HStack(spacing: 12) {
                Button("Add My RV") { addMyRVFromSample() }
                    .buttonStyle(.borderedProminent)
                Button("Remove Sample") { showRemoveSampleConfirm = true }
                    .buttonStyle(.bordered)
            }
        }
        .padding(.vertical, 6)
    }

    private var dashboardList: some View {
        List {
            if SampleDataLoader.hasSampleVehicle(in: vehicles) {
                Section {
                    sampleModeBanner
                }
            }

            if let vehicle = featuredVehicle {
                Section {
                    VehicleCoverCard(
                        vehicle: vehicle,
                        vehicles: vehicles,
                        selectedVehicleID: $featuredVehicleID,
                        onUpdateReadings: { showOdometer = true }
                    )
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
                }
            }

            Section {
                SpendingSummaryCard(summary: SpendingSummaryCalculator.summarize(records: records))
                    .listRowInsets(EdgeInsets())
                    .listRowBackground(Color.clear)
            }

            Section("Rig Binder") {
                NavigationLink {
                    RigBinderHubView()
                } label: {
                    VStack(alignment: .leading, spacing: 6) {
                        Label("Offline documents & equipment", systemImage: "folder.fill")
                            .font(.headline)
                        Text(binderSummary)
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }

            if !checklists.isEmpty {
                Section("Checklists") {
                    ForEach(checklists.prefix(2), id: \.id) { checklist in
                        NavigationLink {
                            ChecklistDetailView(checklist: checklist)
                        } label: {
                            ChecklistRow(checklist: checklist)
                        }
                    }
                }
            }

            urgencySection(title: "Overdue", urgency: .overdue)
            urgencySection(title: "Due Soon", urgency: .dueSoon)
            urgencySection(title: "Upcoming", urgency: .upcoming)

            if rankedReminders.isEmpty {
                Section("Reminders") {
                    Text("No upcoming maintenance. Add a reminder for roof seals, oil, or generator service.")
                        .foregroundStyle(.secondary)
                    Button("Add Reminder") { startAddReminder() }
                }
            }

            Section("Quick Actions") {
                Button("Log Service", systemImage: "wrench.and.screwdriver") { startAddRecord() }
                Button("Add Reminder", systemImage: "bell") { startAddReminder() }
            }
        }
        .listStyle(.insetGrouped)
    }

    @ViewBuilder
    private func urgencySection(title: String, urgency: ReminderUrgency) -> some View {
        let items = rankedReminders.filter { $0.urgency(now: Date()) == urgency }
        if !items.isEmpty {
            Section(title) {
                ForEach(items, id: \.id) { reminder in
                    ReminderUrgencyRow(reminder: reminder) {
                        completingReminder = reminder
                    }
                }
            }
        }
    }

    private var rankedReminders: [MaintenanceReminder] {
        reminders
            .filter(\.hasSchedule)
            .sorted { lhs, rhs in
                let left = lhs.urgency()
                let right = rhs.urgency()
                if left != right { return left < right }
                let leftDate = lhs.dueDate ?? .distantFuture
                let rightDate = rhs.dueDate ?? .distantFuture
                if leftDate != rightDate { return leftDate < rightDate }
                let leftMiles = (lhs.dueOdometer ?? .greatestFiniteMagnitude) - (lhs.vehicle?.currentOdometer ?? 0)
                let rightMiles = (rhs.dueOdometer ?? .greatestFiniteMagnitude) - (rhs.vehicle?.currentOdometer ?? 0)
                return leftMiles < rightMiles
            }
    }

    private var binderSummary: String {
        let expiring = documents.filter { $0.isExpired || $0.isExpiringSoon }.count
        if documents.isEmpty {
            return "Keep insurance, roadside numbers, and appliance specs on this device."
        }
        if expiring > 0 {
            return "\(documents.count) stored · \(expiring) expired or expiring soon"
        }
        return "\(documents.count) stored across the garage"
    }

    private var featuredVehicle: Vehicle? {
        if let featuredVehicleID, let match = vehicles.first(where: { $0.id == featuredVehicleID }) {
            return match
        }
        return vehicles.first
    }

    private func startAddRecord() {
        selectedVehicleForRecord = featuredVehicle
        showAddRecord = true
    }

    private func startAddReminder() {
        selectedVehicleForReminder = featuredVehicle
        showAddReminder = true
    }

    private func loadSample() {
        SampleDataLoader.loadIfAllowed(
            vehicles: vehicles,
            isPro: store.isPro,
            context: modelContext,
            showPaywall: { showPaywall = true }
        )
    }

    private func removeSample() {
        SampleDataLoader.removeSampleVehicles(from: vehicles, context: modelContext)
    }

    private func addMyRVFromSample() {
        SampleDataLoader.removeSampleVehicles(from: vehicles, context: modelContext)
        showAddVehicle = true
    }
}

struct ReminderUrgencyRow: View {
    let reminder: MaintenanceReminder
    var onComplete: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline) {
                Image(systemName: reminder.urgency().symbolName)
                    .foregroundStyle(RigLogTheme.urgencyColor(reminder.urgency()))
                VStack(alignment: .leading, spacing: 2) {
                    Text(reminder.title)
                        .font(.headline)
                    Text(reminder.vehicle?.name ?? "RV")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                Spacer()
                Text(reminder.urgency().title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(RigLogTheme.urgencyColor(reminder.urgency()))
            }

            Text(
                RigLogFormatters.dueDescription(
                    dueDate: reminder.dueDate,
                    dueOdometer: reminder.dueOdometer,
                    currentOdometer: reminder.vehicle?.currentOdometer ?? 0,
                    unit: reminder.vehicle?.distanceUnit ?? .miles
                )
            )
            .font(.subheadline)
            .foregroundStyle(.secondary)

            Button(action: onComplete) {
                Label("Mark Completed", systemImage: "checkmark")
                    .font(.body.weight(.semibold))
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .tint(RigLogTheme.forest)
            .controlSize(.regular)
        }
        .padding(.vertical, 4)
    }
}
