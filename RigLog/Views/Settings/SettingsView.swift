import SwiftData
import SwiftUI
import UserNotifications

struct SettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store
    @Environment(CloudSyncStatusService.self) private var syncStatus
    @Query(sort: \Vehicle.createdAt) private var vehicles: [Vehicle]
    @Query(sort: \TripChecklist.sortOrder) private var checklists: [TripChecklist]

    @AppStorage("defaultDistanceUnit") private var defaultDistanceUnit = DistanceUnit.miles.rawValue
    @AppStorage(SupportedCurrency.storageKey) private var defaultCurrencyCode = SupportedCurrency.defaultCode
    @State private var showPaywall = false
    @State private var backupURL: URL?
    @State private var backupError: String?
    @State private var notificationStatus = "Checking…"
    @State private var showSampleConfirm = false
    @State private var showRemoveSampleConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    Picker("Default Distance Unit", selection: $defaultDistanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.displayName).tag(unit.rawValue)
                        }
                    }
                    Picker("Default Currency", selection: $defaultCurrencyCode) {
                        ForEach(SupportedCurrency.allCases) { currency in
                            Text(currency.displayLabel).tag(currency.rawValue)
                        }
                    }
                } header: {
                    Text("Units")
                } footer: {
                    Text("Applies to new RVs and service records. Existing entries keep their saved unit and currency.")
                }

                Section {
                    LabeledContent("Status", value: store.isPro ? "Pro unlocked" : "Free")
                    if !store.isPro {
                        Button("Upgrade to RigLog Pro") { showPaywall = true }
                    }
                    Button("Restore Purchases") {
                        Task { await store.restore() }
                    }
                    if let status = store.statusMessage {
                        Text(status).font(.footnote).foregroundStyle(RigLogTheme.forest)
                    }
                    if let error = store.errorMessage {
                        Text(error).font(.footnote).foregroundStyle(.red)
                    }
                } header: {
                    Text("RigLog Pro")
                } footer: {
                    Text("Pay once, own forever. No subscriptions.")
                }

                Section {
                    Button("Prepare CSV Backup") { prepareBackup() }
                    if let backupURL {
                        ShareLink(item: backupURL, preview: SharePreview("RigLog CSV Backup", image: Image(systemName: "tablecells"))) {
                            Label("Export CSV Backup", systemImage: "square.and.arrow.up")
                        }
                    }
                    if let backupError {
                        Text(backupError).font(.footnote).foregroundStyle(.red)
                    }
                } header: {
                    Text("Backup")
                } footer: {
                    Text("Exports vehicles, logs, reminders, binder info, and checklists as CSV. Photos and PDFs stay in the app.")
                }

                Section {
                    LabeledContent("Permission", value: notificationStatus)
                } header: {
                    Text("Notifications")
                } footer: {
                    Text("Alerts run locally on this device once you enable reminders.")
                }

                Section {
                    if SampleDataLoader.hasSampleVehicle(in: vehicles) {
                        Text("Sample RV is loaded")
                        Button("Remove Sample RV", role: .destructive) { showRemoveSampleConfirm = true }
                    } else {
                        Button("Load Sample RV") { showSampleConfirm = true }
                    }
                } header: {
                    Text("Sample Data")
                } footer: {
                    Text("Try RigLog with a sample RV. Remove it anytime without touching your own data.")
                }

                Section {
                    HStack(alignment: .top, spacing: 10) {
                        Image(systemName: syncStatus.isActive ? "checkmark.icloud.fill" : "icloud.slash")
                            .foregroundStyle(syncStatus.isActive ? RigLogTheme.forest : RigLogTheme.dueSoon)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(syncStatus.title)
                                .font(.headline)
                            Text(syncStatus.detail)
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.vertical, 4)
                } header: {
                    Text("iCloud Sync")
                } footer: {
                    Text("No account required · Private iCloud sync · Works offline.")
                }

                Section {
                    Text("Your data stays on your device and syncs privately through your Apple ID when iCloud is enabled. No RigLog account, no backend servers, and no tracking.")
                } header: {
                    Text("Privacy")
                }

                Section("About") {
                    LabeledContent("Version", value: Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String ?? "1.0.0")
                    LabeledContent("Build", value: Bundle.main.infoDictionary?["CFBundleVersion"] as? String ?? "1")
                }
            }
            .navigationTitle("Settings")
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .confirmationDialog("Load the sample RV?", isPresented: $showSampleConfirm, titleVisibility: .visible) {
                Button("Load Sample RV") { loadSample() }
            }
            .confirmationDialog("Remove the sample RV?", isPresented: $showRemoveSampleConfirm, titleVisibility: .visible) {
                Button("Remove Sample RV", role: .destructive) { removeSample() }
            } message: {
                Text("This deletes the sample RV and its sample service history, reminders, and documents. Your own RVs and checklists stay.")
            }
            .task {
                defaultCurrencyCode = SupportedCurrency.resolvedDefault(storedCode: defaultCurrencyCode)
                await refreshNotificationStatus()
                await store.refresh()
                await syncStatus.refresh()
            }
        }
    }

    private func prepareBackup() {
        do {
            backupURL = try CSVExportService.writeTemporaryBackup(vehicles: vehicles, checklists: checklists)
            backupError = nil
        } catch {
            backupURL = nil
            backupError = error.localizedDescription
        }
    }

    private func removeSample() {
        SampleDataLoader.removeSampleVehicles(from: vehicles, context: modelContext)
    }

    private func loadSample() {
        SampleDataLoader.loadIfAllowed(
            vehicles: vehicles,
            isPro: store.isPro,
            context: modelContext,
            showPaywall: { showPaywall = true }
        )
    }

    private func refreshNotificationStatus() async {
        let status = await NotificationService.shared.authorizationStatus()
        switch status {
        case .authorized, .provisional, .ephemeral:
            notificationStatus = "Allowed"
        case .denied:
            notificationStatus = "Denied in Settings"
        case .notDetermined:
            notificationStatus = "Not requested yet"
        @unknown default:
            notificationStatus = "Unknown"
        }
    }
}
