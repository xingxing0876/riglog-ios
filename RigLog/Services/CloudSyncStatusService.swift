import CloudKit
import Foundation
import Observation

@MainActor
@Observable
final class CloudSyncStatusService {
    enum Availability: Equatable {
        case active
        case signedOut
        case unavailable
        case localFallback
    }

    private(set) var usesCloudKit: Bool
    private(set) var accountStatus: CKAccountStatus = .couldNotDetermine
    private(set) var availability: Availability = .localFallback

    init(usesCloudKit: Bool) {
        self.usesCloudKit = usesCloudKit
        self.availability = usesCloudKit ? .unavailable : .localFallback
    }

    var title: String {
        switch availability {
        case .active:
            return "iCloud Sync Active"
        case .signedOut:
            return "iCloud Signed Out"
        case .unavailable:
            return "iCloud Unavailable"
        case .localFallback:
            return "On-Device Storage"
        }
    }

    var detail: String {
        switch availability {
        case .active:
            return "iCloud Sync Active · Automatic across your devices, no account needed"
        case .signedOut:
            return "Your data is safely stored on this device. Sign in to iCloud in iOS Settings to turn on private sync across your devices."
        case .unavailable:
            return "Your data is safely stored on this device. iCloud sync is unavailable right now. Check iCloud in iOS Settings and try again."
        case .localFallback:
            return "Your data is safely stored on this device. iCloud sync could not start, so RigLog is using a local-only store. Enable iCloud in iOS Settings if you want automatic backup."
        }
    }

    var isActive: Bool {
        availability == .active
    }

    func refresh() async {
        guard usesCloudKit else {
            availability = .localFallback
            return
        }

        do {
            let status = try await CKContainer(identifier: RigLogConstants.iCloudContainerIdentifier).accountStatus()
            accountStatus = status
            switch status {
            case .available:
                availability = .active
            case .noAccount:
                availability = .signedOut
            case .restricted, .couldNotDetermine, .temporarilyUnavailable:
                availability = .unavailable
            @unknown default:
                availability = .unavailable
            }
        } catch {
            accountStatus = .couldNotDetermine
            availability = .unavailable
        }
    }
}
