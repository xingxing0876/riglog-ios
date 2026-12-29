import Foundation

enum AppGroup {
    static let identifier = "group.com.riglog.app"
    static let snapshotKey = "riglog.widget.snapshot"
    static let primaryVehicleIDKey = "riglog.primaryVehicleID"

    /// Shared defaults when the App Group is provisioned; otherwise the process-local store.
    static var defaults: UserDefaults {
        UserDefaults(suiteName: identifier) ?? .standard
    }

    static var isProvisioned: Bool {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier) != nil
    }
}
