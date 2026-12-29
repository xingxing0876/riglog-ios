import SwiftUI

struct PaywallView: View {
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("RigLog Pro")
                            .font(.largeTitle.bold())
                        Text("Pay once, own forever. No subscriptions.")
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        benefit(symbol: "bus.fill", title: "Unlimited RVs", detail: "Keep every coach, trailer, and van in one garage.")
                        benefit(symbol: "folder.fill", title: "Unlimited Rig Binder", detail: "Store insurance, registration, roadside contacts, manuals, and appliance specs offline. Free accounts include 3 documents.")
                        benefit(symbol: "doc.richtext.fill", title: "Clean Resale History PDF Export", detail: "Share an unwatermarked maintenance history with buyers and dealers.")
                        benefit(symbol: "square.and.arrow.up", title: "No lock-in: export CSV/PDF anytime", detail: "Back up vehicles, service history, reminders, Rig Binder details, and checklists whenever you want.")
                        benefit(symbol: "heart.fill", title: "Support Indie Development", detail: "A single purchase funds continued updates. No ads and no account.")
                    }
                    .rigLogCard()

                    VStack(spacing: 12) {
                        Button {
                            Task { await store.purchase() }
                        } label: {
                            if store.purchaseInFlight {
                                ProgressView()
                                    .frame(maxWidth: .infinity)
                            } else {
                                Text("Unlock RigLog Pro for \(store.displayPrice)")
                                    .font(.headline)
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(store.purchaseInFlight)
                        .controlSize(.large)

                        Button("Restore Purchases") {
                            Task { await store.restore() }
                        }
                        .disabled(store.purchaseInFlight)

                        Text("Payment is charged to your Apple ID. RigLog Pro is a one-time non-consumable purchase.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .multilineTextAlignment(.center)
                    }

                    if let status = store.statusMessage {
                        Text(status)
                            .font(.callout)
                            .foregroundStyle(RigLogTheme.forest)
                    }
                    if let error = store.errorMessage {
                        Text(error)
                            .font(.callout)
                            .foregroundStyle(.red)
                    }
                }
                .padding()
            }
            .background(Color(.systemGroupedBackground))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
            }
            .onChange(of: store.isPro) { _, isPro in
                if isPro { dismiss() }
            }
            .task {
                await store.refresh()
            }
        }
    }

    private func benefit(symbol: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: symbol)
                .font(.title2)
                .foregroundStyle(RigLogTheme.accent)
                .frame(width: 32)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }
}

#Preview {
    PaywallView()
        .environment(StoreManager())
}
