import SwiftUI

struct PaywallView: View {
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var showRestoreSuccess = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 24) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("RigLog Pro")
                            .font(.largeTitle.bold())
                        Text("Pay once, own forever. No subscriptions.")
                        Text("No Account Required · Private iCloud Sync · Works Offline")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                            .font(.title3)
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 16) {
                        benefit(symbol: "bus.fill", title: "Unlimited RVs", detail: "Keep every coach, trailer, and van in one garage.")
                        benefit(symbol: "folder.fill", title: "Unlimited Rig Binder", detail: "Store insurance, registration, roadside contacts, manuals, and appliance specs offline. Free accounts include 3 documents.")
                        benefit(symbol: "doc.richtext.fill", title: "Clean Resale History PDF Export", detail: "Share an unwatermarked maintenance history with buyers and dealers.")
                        benefit(symbol: "square.and.arrow.up", title: "Free CSV backup anytime · Clean resale PDF with Pro", detail: "Export a CSV backup whenever you want. RigLog Pro unlocks a clean, unwatermarked resale PDF.")
                        benefit(symbol: "heart.fill", title: "Support Indie Development", detail: "A single purchase funds continued updates. No ads and no account.")
                    }
                    .rigLogCard()

                    VStack(spacing: 12) {
                        purchaseButton

                        if !store.isLoading && store.product == nil {
                            Button("Retry") {
                                Task { await store.loadProducts() }
                            }
                            .disabled(store.purchaseInFlight)
                        }

                        Button("Restore Purchases") {
                            Task { await restorePurchases() }
                        }
                        .disabled(store.purchaseInFlight || store.isLoading)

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
            .alert("Purchase Restored", isPresented: $showRestoreSuccess) {
                Button("Done") { dismiss() }
            } message: {
                Text(store.statusMessage ?? "RigLog Pro has been restored.")
            }
            .onChange(of: store.isPro) { _, isPro in
                if isPro && !showRestoreSuccess && store.statusMessage?.contains("unlocked") == true {
                    dismiss()
                }
            }
            .task {
                await store.refresh()
            }
        }
    }

    @ViewBuilder
    private var purchaseButton: some View {
        Button {
            Task { await purchase() }
        } label: {
            if store.purchaseInFlight || store.isLoading {
                HStack(spacing: 8) {
                    ProgressView()
                    Text(store.isLoading ? "Loading price…" : "Purchasing…")
                }
                .frame(maxWidth: .infinity)
            } else if let price = store.product?.displayPrice {
                Text("Unlock RigLog Pro for \(price)")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            } else {
                Text("Price Unavailable")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
            }
        }
        .buttonStyle(.borderedProminent)
        .disabled(store.purchaseInFlight || store.isLoading || store.product == nil)
        .controlSize(.large)
    }

    private func purchase() async {
        await store.purchase()
        if store.isPro {
            dismiss()
        }
    }

    private func restorePurchases() async {
        await store.restore()
        if store.isPro {
            showRestoreSuccess = true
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
