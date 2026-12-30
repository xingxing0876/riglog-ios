import PhotosUI
import SwiftUI
import UIKit

struct PhotoAttachmentSection: View {
    @Binding var imageData: Data?
    @State private var pickerItem: PhotosPickerItem?
    @State private var loadError: String?
    @State private var showCamera = false
    @State private var showCameraUnavailable = false

    var body: some View {
        Group {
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

                Button {
                    takePhotoTapped()
                } label: {
                    Label("Take Photo", systemImage: "camera")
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
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(
                onCapture: { data in
                    imageData = data
                    pickerItem = nil
                    loadError = nil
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
            Text("Camera capture requires a physical iPhone. Use Add Receipt Photo to choose an image from the library on Simulator.")
        }
    }

    private func takePhotoTapped() {
        if CameraCaptureSupport.isCameraAvailable {
            showCamera = true
        } else {
            showCameraUnavailable = true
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
