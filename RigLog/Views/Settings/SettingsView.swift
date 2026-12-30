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
                Section("Units") {
                    Picker("Default Distance Unit", selection: $defaultDistanceUnit) {
                        ForEach(DistanceUnit.allCases) { unit in
                            Text(unit.displayName).tag(unit.rawValue)
                        }
                    }
                    Text("New RVs use this unit. Existing profiles keep the unit saved on each vehicle.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Picker("Default Currency", selection: $defaultCurrencyCode) {
                        ForEach(SupportedCurrency.allCases) { currency in
                            Text(currency.displayLabel).tag(currency.rawValue)
                        }
                    }
                    Text("New service records use this currency. Existing records keep the currency saved on each entry.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("RigLog Pro") {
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
                    Text("Pay once, own forever. No subscriptions.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Backup") {
                    Button("Prepare CSV Backup") { prepareBackup() }
                    if let backupURL {
                        ShareLink(item: backupURL, preview: SharePreview("RigLog CSV Backup", image: Image(systemName: "tablecells"))) {
                            Label("Export CSV Backup", systemImage: "square.and.arrow.up")
                        }
                    }
                    if let backupError {
                        Text(backupError).font(.footnote).foregroundStyle(.red)
                    }
                    Text("The CSV includes vehicles, service records, reminders, Rig Binder details, and checklists. Photos and PDFs stay in the app database on this device. You can export CSV or PDF anytime.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Notifications") {
                    LabeledContent("Permission", value: notificationStatus)
                    Text("RigLog asks for permission when you save a reminder with alerts enabled. Notifications stay on this device.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Sample Data") {
                    if SampleDataLoader.hasSampleVehicle(in: vehicles) {
                        Text("Sample RV is loaded")
                            .font(.subheadline.weight(.semibold))
                        Button("Remove Sample RV", role: .destructive) { showRemoveSampleConfirm = true }
                        Text("Removes the sample van and its sample records, reminders, and documents. Your own RVs stay in the garage.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    } else {
                        Button("Load Sample RV") { showSampleConfirm = true }
                        Text("Adds a sample Class B van with service history, reminders, and Rig Binder documents for screenshots and testing.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                Section("iCloud Sync") {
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
                    Text("No Account Required · Private iCloud Sync · Works Offline")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }

                Section("Privacy") {
                    Text("RigLog stores your RV profiles, maintenance logs, reminders, Rig Binder documents, checklists, and attachments on this device. When iCloud is available, the same private Apple ID sync keeps a backup across your devices. There is no RigLog login, no backend, and no analytics. Purchases are handled by Apple through StoreKit.")
                    Text("Nothing is uploaded to a RigLog server because RigLog does not operate one.")
                        .foregroundStyle(.secondary)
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
