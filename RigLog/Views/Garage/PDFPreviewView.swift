import SwiftUI

struct PDFPreviewView: View {
    @Environment(StoreManager.self) private var store
    @Environment(\.dismiss) private var dismiss

    let vehicle: Vehicle

    @State private var pdfData: Data?
    @State private var shareURL: URL?
    @State private var showPaywall = false
    @State private var exportError: String?

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                if !store.isPro {
                    upgradeBanner
                }

                if let pdfData {
                    PDFKitView(data: pdfData)
                } else {
                    ProgressView("Preparing history PDF…")
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                }

                if let exportError {
                    Text(exportError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                        .padding()
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Resale History")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Close") { dismiss() }
                }
                ToolbarItem(placement: .primaryAction) {
                    if store.isPro, let shareURL {
                        ShareLink(item: shareURL, preview: SharePreview("\(vehicle.name) Maintenance History", image: Image(systemName: "doc.richtext"))) {
                            Image(systemName: "square.and.arrow.up")
                        }
                    } else {
                        Button("Export") { showPaywall = true }
                    }
                }
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .task(id: store.isPro) {
                regenerate()
            }
        }
    }

    private var upgradeBanner: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Preview includes a RigLog Pro watermark.")
                .font(.subheadline.weight(.semibold))
            Text("Upgrade once to export a clean, unwatermarked PDF for buyers and dealers.")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Button("Unlock Clean Export") { showPaywall = true }
                .buttonStyle(.borderedProminent)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
    }

    private func regenerate() {
        let payload = PDFExportPayload(
            vehicle: vehicle,
            records: vehicle.recordList,
            watermarked: !store.isPro
        )
        let data = PDFExportService.makePDF(payload: payload)
        pdfData = data
        do {
            shareURL = try PDFExportService.writeTemporaryPDF(payload: payload)
            exportError = nil
        } catch {
            shareURL = nil
            exportError = error.localizedDescription
        }
    }
}
