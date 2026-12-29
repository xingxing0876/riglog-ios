import PhotosUI
import SwiftUI
import UIKit

struct PhotoAttachmentSection: View {
    @Binding var imageData: Data?
    @State private var pickerItem: PhotosPickerItem?
    @State private var loadError: String?

    var body: some View {
        Section("Receipt or Photo") {
            if let imageData, let image = UIImage(data: imageData) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFit()
                    .frame(maxHeight: 220)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .accessibilityLabel("Attached receipt photo")

                Button("Remove Photo", role: .destructive) {
                    self.imageData = nil
                    pickerItem = nil
                }
            }

            PhotosPicker(selection: $pickerItem, matching: .images, photoLibrary: .shared()) {
                Label(imageData == nil ? "Add Receipt Photo" : "Replace Photo", systemImage: "photo.on.rectangle")
            }
            .onChange(of: pickerItem) { _, newItem in
                Task { await load(newItem) }
            }

            if let loadError {
                Text(loadError)
                    .font(.caption)
                    .foregroundStyle(.red)
            }
        }
    }

    @MainActor
    private func load(_ item: PhotosPickerItem?) async {
        loadError = nil
        guard let item else { return }
        do {
            guard let data = try await item.loadTransferable(type: Data.self) else {
                loadError = "The selected photo could not be loaded."
                return
            }
            imageData = ImageCompressor.jpegData(from: data) ?? data
        } catch {
            loadError = error.localizedDescription
        }
    }
}
