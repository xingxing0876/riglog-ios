import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct VehicleCoverCard: View {
    @Bindable var vehicle: Vehicle
    var vehicles: [Vehicle] = []
    var selectedVehicleID: Binding<UUID?>? = nil
    var showsQuickStats: Bool = true
    var allowsPhotoEditing: Bool = true
    var onUpdateReadings: (() -> Void)? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if vehicles.count > 1, let selectedVehicleID {
                vehicleSwitcher(selectedVehicleID)
                    .padding(.horizontal, 14)
                    .padding(.top, 12)
                    .padding(.bottom, 10)
            }

            VehicleCoverBanner(vehicle: vehicle, allowsPhotoEditing: allowsPhotoEditing)

            if showsQuickStats {
                quickStats
            }
        }
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .strokeBorder(Color.primary.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: Color.black.opacity(0.08), radius: 10, y: 4)
    }

    private func vehicleSwitcher(_ selectedVehicleID: Binding<UUID?>) -> some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(vehicles, id: \.id) { item in
                    let isSelected = item.id == vehicle.id
                    Button {
                        selectedVehicleID.wrappedValue = item.id
                    } label: {
                        Text(item.name)
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 6)
                            .background(isSelected ? RigLogTheme.forest : Color(.tertiarySystemFill), in: Capsule())
                            .foregroundStyle(isSelected ? Color.white : Color.primary)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }

    private var quickStats: some View {
        Button {
            onUpdateReadings?()
        } label: {
            HStack(spacing: 0) {
                statColumn(
                    title: "Odometer",
                    value: RigLogFormatters.odometer(vehicle.currentOdometer, unit: vehicle.distanceUnit)
                )
                Divider()
                    .frame(height: 36)
                statColumn(
                    title: "Generator Hours",
                    value: RigLogFormatters.hours(vehicle.generatorHours)
                )
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 12)
        }
        .buttonStyle(.plain)
        .disabled(onUpdateReadings == nil)
        .accessibilityHint("Updates odometer and generator hours")
    }

    private func statColumn(title: String, value: String) -> some View {
        HStack(alignment: .center, spacing: 8) {
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Text(value)
                    .font(.headline)
                    .foregroundStyle(.primary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 4)
            Image(systemName: "pencil")
                .font(.caption.weight(.semibold))
                .foregroundStyle(.tertiary)
            Image(systemName: "chevron.right")
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal, 10)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct VehicleCoverBanner: View {
    @Environment(\.modelContext) private var modelContext
    @Bindable var vehicle: Vehicle
    var allowsPhotoEditing: Bool = true
    var height: CGFloat = 180

    @State private var pickerItem: PhotosPickerItem?
    @State private var showSourceDialog = false
    @State private var showLibraryPicker = false
    @State private var showCamera = false
    @State private var showCameraUnavailable = false
    @State private var loadError: String?

    var body: some View {
        ZStack(alignment: .bottomLeading) {
            bannerBackground
            LinearGradient(
                colors: [.clear, .black.opacity(0.72)],
                startPoint: .center,
                endPoint: .bottom
            )
            bannerCaption
        }
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .clipped()
        .overlay(alignment: .topTrailing) {
            if allowsPhotoEditing {
                Button {
                    showSourceDialog = true
                } label: {
                    Image(systemName: "camera.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(10)
                        .background(.black.opacity(0.38), in: Circle())
                }
                .padding(12)
                .accessibilityLabel("Update cover photo")
            }
        }
        .overlay(alignment: .topLeading) {
            if let loadError {
                Text(loadError)
                    .font(.caption2)
                    .foregroundStyle(.white)
                    .padding(8)
                    .background(.red.opacity(0.8), in: Capsule())
                    .padding(12)
            }
        }
        .confirmationDialog("Cover Photo", isPresented: $showSourceDialog, titleVisibility: .visible) {
            Button("Take Photo") { takePhotoTapped() }
            Button("Choose from Library") { showLibraryPicker = true }
            if vehicle.coverPhotoData != nil {
                Button("Remove Photo", role: .destructive) {
                    vehicle.coverPhotoData = nil
                    pickerItem = nil
                    RigLogPersistence.save(modelContext)
                }
            }
        }
        .photosPicker(isPresented: $showLibraryPicker, selection: $pickerItem, matching: .images, photoLibrary: .shared())
        .onChange(of: pickerItem) { _, newItem in
            Task { await load(newItem) }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPicker(
                onCapture: { data in
                    vehicle.coverPhotoData = data
                    pickerItem = nil
                    loadError = nil
                    showCamera = false
                    RigLogPersistence.save(modelContext)
                },
                onCancel: { showCamera = false }
            )
            .ignoresSafeArea()
        }
        .alert("Camera Unavailable", isPresented: $showCameraUnavailable) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Camera capture requires a physical iPhone. Use Choose from Library to pick a cover photo on Simulator.")
        }
    }

    @ViewBuilder
    private var bannerBackground: some View {
        if let data = vehicle.coverPhotoData, let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else {
            LinearGradient(
                colors: [
                    RigLogTheme.forest,
                    RigLogTheme.forestDark,
                    RigLogTheme.clay.opacity(0.85)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            Image(systemName: vehicle.rvType.symbolName)
                .font(.system(size: 54, weight: .semibold))
                .foregroundStyle(.white.opacity(0.28))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
    }

    private var bannerCaption: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(vehicle.name)
                .font(.title2.bold())
                .foregroundStyle(.white)
            Text(vehicle.yearMakeModel)
                .font(.subheadline)
                .foregroundStyle(.white.opacity(0.9))
            HStack(spacing: 8) {
                coverPill(vehicle.rvType.rawValue)
                if vehicle.isSampleVehicle {
                    coverPill("Sample")
                }
            }
        }
        .padding(16)
    }

    private func coverPill(_ title: String) -> some View {
        Text(title)
            .font(.caption.weight(.semibold))
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(.white.opacity(0.18), in: Capsule())
            .foregroundStyle(.white)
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
            vehicle.coverPhotoData = ImageCompressor.jpegData(from: data) ?? data
            RigLogPersistence.save(modelContext)
        } catch {
            loadError = error.localizedDescription
        }
    }
}

struct VehicleCoverThumbnail: View {
    let vehicle: Vehicle

    var body: some View {
        Group {
            if let data = vehicle.coverPhotoData, let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(RigLogTheme.forest.opacity(0.14))
                    Image(systemName: vehicle.rvType.symbolName)
                        .font(.body.weight(.semibold))
                        .foregroundStyle(RigLogTheme.forest)
                }
            }
        }
        .frame(width: 44, height: 44)
        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
        .accessibilityHidden(true)
    }
}
