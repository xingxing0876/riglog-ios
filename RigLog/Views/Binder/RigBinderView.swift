import SwiftData
import SwiftUI

struct RigBinderView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(StoreManager.self) private var store
    @Query(sort: \RigDocument.createdAt, order: .reverse) private var allDocuments: [RigDocument]

    let vehicle: Vehicle

    @State private var showAdd = false
    @State private var showPaywall = false

    var body: some View {
        Group {
            if documents.isEmpty {
                EmptyStateView(
                    symbolName: "folder",
                    title: "Rig Binder is Empty",
                    message: "Keep insurance, registration, roadside numbers, manuals, and appliance specs with this RV. Free accounts include 3 documents across the garage.",
                    primaryTitle: "Add Document",
                    primaryAction: addTapped
                )
            } else {
                List {
                    if !store.isPro {
                        Section {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Free Rig Binder includes 3 documents.")
                                    .font(.subheadline.weight(.semibold))
                                Text("\(ProAccess.billableDocumentCount(allDocuments)) of \(ProAccess.freeDocumentLimit) used across your garage. Upgrade once for unlimited storage.")
                                    .font(.footnote)
                                    .foregroundStyle(.secondary)
                                Button("See RigLog Pro") { showPaywall = true }
                            }
                            .padding(.vertical, 4)
                        }
                    }

                    Section("Documents") {
                        ForEach(documents, id: \.id) { document in
                            NavigationLink {
                                RigDocumentDetailView(document: document)
                            } label: {
                                RigDocumentRow(document: document)
                            }
                        }
                        .onDelete(perform: delete)
                    }
                }
                .listStyle(.insetGrouped)
            }
        }
        .navigationTitle("Rig Binder")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(action: addTapped) {
                    Image(systemName: "plus")
                }
                .accessibilityLabel("Add Document")
            }
        }
        .sheet(isPresented: $showAdd) {
            RigDocumentFormView(vehicle: vehicle)
        }
        .sheet(isPresented: $showPaywall) {
            PaywallView()
        }
    }

    private var documents: [RigDocument] {
        vehicle.documentList.sorted { $0.createdAt > $1.createdAt }
    }

    private func addTapped() {
        if !vehicle.isSampleVehicle && ProAccess.requiresPaywallToAddDocument(currentCount: ProAccess.billableDocumentCount(allDocuments), isPro: store.isPro) {
            showPaywall = true
        } else {
            showAdd = true
        }
    }

    private func delete(at offsets: IndexSet) {
        for index in offsets {
            modelContext.delete(documents[index])
        }
        RigLogPersistence.save(modelContext)
    }
}

struct RigDocumentRow: View {
    let document: RigDocument

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: document.category.symbolName)
                .foregroundStyle(RigLogTheme.accent)
                .frame(width: 24)
            VStack(alignment: .leading, spacing: 4) {
                Text(document.title)
                    .font(.headline)
                Text(document.category.rawValue)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                if !document.referenceNumber.isEmpty {
                    Text(document.referenceNumber)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                if let expirationDate = document.expirationDate {
                    Text(expirationLabel(for: expirationDate))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(expirationColor)
                }
            }
            Spacer()
            if document.hasAttachment {
                Image(systemName: document.attachmentIsPDF ? "doc.richtext" : "photo")
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(document.attachmentIsPDF ? "PDF attached" : "Photo attached")
            }
        }
        .padding(.vertical, 2)
    }

    private var expirationColor: Color {
        if document.isExpired { return .red }
        if document.isExpiringSoon { return RigLogTheme.dueSoon }
        return .secondary
    }

    private func expirationLabel(for date: Date) -> String {
        let formatted = RigLogFormatters.mediumDate.string(from: date)
        if document.isExpired { return "Expired \(formatted)" }
        if document.isExpiringSoon { return "Expires soon · \(formatted)" }
        return "Expires \(formatted)"
    }
}
