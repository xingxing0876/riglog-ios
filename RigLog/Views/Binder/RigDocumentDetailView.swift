import SwiftData
import SwiftUI
import UIKit

struct RigDocumentDetailView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    let document: RigDocument

    @State private var showEditor = false
    @State private var confirmDelete = false
    @State private var shareURL: URL?
    @State private var shareError: String?

    var body: some View {
        List {
            Section("Document") {
                LabeledContent("Title", value: document.title)
                LabeledContent("Category", value: document.category.rawValue)
                if let vehicle = document.vehicle {
                    LabeledContent("RV", value: vehicle.name)
                }
                if !document.referenceNumber.isEmpty {
                    LabeledContent("Reference", value: document.referenceNumber)
                }
                if let expirationDate = document.expirationDate {
                    LabeledContent("Expires", value: RigLogFormatters.longDate.string(from: expirationDate))
                    if document.isExpired {
                        Text("This document is expired.")
                            .foregroundStyle(.red)
                    } else if document.isExpiringSoon {
                        Text("This document expires within 30 days.")
                            .foregroundStyle(RigLogTheme.dueSoon)
                    }
                }
            }

            if document.category == .roadsideAssistance,
               let url = PhoneNumberDetector.telURL(from: document.referenceNumber) {
                Section("Roadside") {
                    Link(destination: url) {
                        Label("Call \(document.referenceNumber)", systemImage: "phone.fill")
                    }
                }
            }

            if !document.notes.isEmpty {
                Section("Notes") {
                    Text(document.notes)
                }
            }

            if let data = document.attachmentData {
                Section("Attachment") {
                    if document.attachmentIsPDF {
                        PDFKitView(data: data)
                            .frame(minHeight: 360)
                            .listRowInsets(EdgeInsets())
                    } else if let image = UIImage(data: data) {
                        Image(uiImage: image)
                            .resizable()
                            .scaledToFit()
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                            .accessibilityLabel("Document photo")
                    }

                    if let shareURL {
                        ShareLink(
                            item: shareURL,
                            preview: SharePreview(
                                document.title,
                                image: Image(systemName: document.attachmentIsPDF ? "doc.richtext" : "photo")
                            )
                        ) {
                            Label("Share Attachment", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            } else {
                Section("Share") {
                    ShareLink(item: shareSummary) {
                        Label("Share Document Details", systemImage: "square.and.arrow.up")
                    }
                }
            }

            if let shareError {
                Section {
                    Text(shareError)
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }
        }
        .navigationTitle(document.title)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button("Edit") { showEditor = true }
            }
            ToolbarItem(placement: .destructiveAction) {
                Button("Delete", role: .destructive) { confirmDelete = true }
            }
        }
        .sheet(isPresented: $showEditor) {
            if let vehicle = document.vehicle {
                RigDocumentFormView(vehicle: vehicle, document: document)
            }
        }
        .confirmationDialog("Delete this document?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete Document", role: .destructive) {
                modelContext.delete(document)
                RigLogPersistence.save(modelContext)
                dismiss()
            }
        }
        .task(id: document.attachmentData) {
            prepareShareFile()
        }
    }

    private var shareSummary: String {
        var lines = [
            document.title,
            document.category.rawValue
        ]
        if let vehicle = document.vehicle {
            lines.append(vehicle.name)
        }
        if !document.referenceNumber.isEmpty {
            lines.append("Reference: \(document.referenceNumber)")
        }
        if let expirationDate = document.expirationDate {
            lines.append("Expires: \(RigLogFormatters.longDate.string(from: expirationDate))")
        }
        if !document.notes.isEmpty {
            lines.append(document.notes)
        }
        return lines.joined(separator: "\n")
    }

    private func prepareShareFile() {
        shareError = nil
        guard let data = document.attachmentData else {
            shareURL = nil
            return
        }
        do {
            shareURL = try DocumentAttachmentStore.writeTemporaryFile(
                data: data,
                filename: document.attachmentFilename,
                isPDF: document.attachmentIsPDF
            )
        } catch {
            shareURL = nil
            shareError = error.localizedDescription
        }
    }
}
