import PhotosUI
import SwiftData
import SwiftUI
import UniformTypeIdentifiers
import UIKit

struct RigDocumentFormView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Environment(StoreManager.self) private var store
    @Query private var allDocuments: [RigDocument]

    let vehicle: Vehicle
    var document: RigDocument?

    @State private var title = ""
    @State private var category: DocumentCategory = .insurance
    @State private var referenceNumber = ""
    @State private var hasExpiration = false
    @State private var expirationDate = Date()
    @State private var notes = ""
    @State private var attachmentData: Data?
    @State private var attachmentFilename: String?
    @State private var attachmentIsPDF = false
    @State private var pickerItem: PhotosPickerItem?
    @State private var showPDFImporter = false
    @State private var showPaywall = false
    @State private var showCamera = false
    @State private var showCameraUnavailable = false
    @State private var attachmentError: String?
    @State private var showPDFTooLarge = false
    @State private var hasAttemptedSubmit = false
    @State private var titleTouched = false
    @State private var formReady = false

    var body: some View {
        NavigationStack {
            Form {
                Section("Document") {
                    TextField("Title", text: $title)
                        .onChange(of: title) { _, _ in
                            if formReady { titleTouched = true }
                        }
                    ValidationMessageText(
                        message: FormValidationDisplay.message(
                            for: InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxDocumentTitleLength),
                            value: title,
                            required: true,
                            touched: titleTouched,
                            submitted: hasAttemptedSubmit
                        )
                    )
                    Picker("Category", selection: $category) {
                        ForEach(DocumentCategory.allCases) { item in
                            Label(item.rawValue, systemImage: item.symbolName).tag(item)
                        }
                    }
                    LabeledInputField(
                        label: "Reference",
                        text: $referenceNumber,
                        prompt: category.referencePlaceholder,
                        autocapitalization: .never
                    )
                    ValidationMessageText(message: InputValidator.validateReferenceNumber(referenceNumber).message)
                    Toggle("Has expiration date", isOn: $hasExpiration)
                    if hasExpiration {
                        DatePicker("Expires", selection: $expirationDate, displayedComponents: .date)
                    }
                }

                Section("Notes") {
                    TextField("Notes", text: $notes, axis: .vertical)
                        .lineLimit(3...8)
                    ValidationMessageText(message: InputValidator.validateNotes(notes).message)
                }

                Section("Attachment") {
                    attachmentPreview

                    Button {
                        takePhotoTapped()
                    } label: {
                        Label("Take Photo", systemImage: "camera")
                    }

                    PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                        Label(attachmentData == nil || attachmentIsPDF ? "Attach Photo" : "Replace Photo", systemImage: "photo.on.rectangle")
                    }
                    .onChange(of: pickerItem) { _, newItem in
                        Task { await loadPhoto(newItem) }
                    }

                    Button {
                        showPDFImporter = true
                    } label: {
                        Label(attachmentIsPDF ? "Replace PDF" : "Attach PDF", systemImage: "doc.richtext")
                    }

                    if attachmentData != nil {
                        Button("Remove Attachment", role: .destructive) {
                            clearAttachment()
                        }
                    }

                    if let attachmentError {
                        Text(attachmentError)
                            .font(.caption)
                            .foregroundStyle(.red)
                    }

                    Text("Photos are compressed and stored on this device. PDFs stay in the RigLog database and are never uploaded. PDF attachments must be 20 MB or smaller.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle(document == nil ? "Add Document" : "Edit Document")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") { save() }
                }
            }
            .fileImporter(
                isPresented: $showPDFImporter,
                allowedContentTypes: [.pdf],
                allowsMultipleSelection: false
            ) { result in
                importPDF(result)
            }
            .sheet(isPresented: $showPaywall) {
                PaywallView()
            }
            .fullScreenCover(isPresented: $showCamera) {
                CameraPicker(
                    onCapture: { data in
                        attachmentData = data
                        attachmentFilename = "\(sanitizedTitle).jpg"
                        attachmentIsPDF = false
                        pickerItem = nil
                        attachmentError = nil
                        showCamera = false
                    },
                    onCancel: {
                        showCamera = false
                    }
                )
                .ignoresSafeArea()
            }
            .alert("Camera Unavailable", isPresented: $showCameraUnavailable) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Camera capture requires a physical iPhone. Use Attach Photo to choose an image from the library on Simulator.")
            }
            .alert("PDF Too Large", isPresented: $showPDFTooLarge) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(InputValidator.pdfTooLargeMessage)
            }
            .rigLogKeyboardDismiss()
            .onAppear {
                populate()
                formReady = true
            }
        }
    }

    @ViewBuilder
    private var attachmentPreview: some View {
        if let attachmentData {
            if attachmentIsPDF {
                Label(attachmentFilename ?? "PDF attached", systemImage: "doc.richtext.fill")
                    .foregroundStyle(.secondary)
            } else if let image = UIImage(data: attachmentData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 180)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityLabel("Attached document photo")
            }
        }
    }

    private func populate() {
        guard let document else { return }
        title = document.title
        category = document.category
        referenceNumber = document.referenceNumber
        if let expiration = document.expirationDate {
            hasExpiration = true
            expirationDate = expiration
        }
        notes = document.notes
        attachmentData = document.attachmentData
        attachmentFilename = document.attachmentFilename
        attachmentIsPDF = document.attachmentIsPDF
    }

    private func takePhotoTapped() {
        if CameraCaptureSupport.isCameraAvailable {
            showCamera = true
        } else {
            showCameraUnavailable = true
        }
    }

    @MainActor
    private func loadPhoto(_ item: PhotosPickerItem?) async {
        attachmentError = nil
        guard let item else { return }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                attachmentError = "The selected photo could not be loaded."
                return
            }
            attachmentData = ImageCompressor.jpegData(from: data) ?? data
            attachmentFilename = "\(sanitizedTitle).jpg"
            attachmentIsPDF = false
        } catch {
            attachmentError = error.localizedDescription
        }
    }

    private func importPDF(_ result: Result<[URL], Error>) {
        attachmentError = nil
        switch result {
        case .success(let urls):
            guard let url = urls.first else { return }
            do {
                let loaded = try DocumentAttachmentStore.loadPDF(from: url)
                attachmentData = loaded.data
                attachmentFilename = loaded.filename
                attachmentIsPDF = true
                pickerItem = nil
            } catch DocumentAttachmentError.pdfTooLarge {
                showPDFTooLarge = true
            } catch {
                attachmentError = "The PDF could not be imported. \(error.localizedDescription)"
            }
        case .failure(let error):
            attachmentError = error.localizedDescription
        }
    }

    private func clearAttachment() {
        attachmentData = nil
        attachmentFilename = nil
        attachmentIsPDF = false
        pickerItem = nil
    }

    private var sanitizedTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "document" : trimmed.replacingOccurrences(of: "/", with: "-")
    }

    private var canSave: Bool {
        InputValidator.firstInvalid([
            InputValidator.validateRequiredTitle(title, maxLength: InputValidator.maxDocumentTitleLength),
            InputValidator.validateReferenceNumber(referenceNumber),
            InputValidator.validateNotes(notes)
        ]).isValid
    }

    private func save() {
        if document == nil && !vehicle.isSampleVehicle && ProAccess.requiresPaywallToAddDocument(currentCount: ProAccess.billableDocumentCount(allDocuments), isPro: store.isPro) {
            showPaywall = true
            return
        }

        hasAttemptedSubmit = true
        guard canSave else { return }
        if attachmentIsPDF, let attachmentData, !InputValidator.isPDFWithinLimit(attachmentData.count) {
            showPDFTooLarge = true
            return
        }
        let trimmed = InputValidator.trimmed(title)

        let target = document ?? RigDocument(title: trimmed, vehicle: vehicle)
        if document == nil {
            modelContext.insert(target)
        }
        target.title = trimmed
        target.category = category
        target.referenceNumber = InputValidator.trimmed(referenceNumber)
        target.expirationDate = hasExpiration ? expirationDate : nil
        target.notes = notes
        target.attachmentData = attachmentData
        target.attachmentFilename = attachmentFilename
        target.attachmentIsPDF = attachmentIsPDF && attachmentData != nil
        target.vehicle = vehicle

        RigLogPersistence.save(modelContext)
        dismiss()
    }
}
