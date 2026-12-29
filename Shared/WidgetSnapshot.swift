import Foundation

struct WidgetSnapshot: Codable, Equatable, Sendable {
    var vehicleName: String
    var vehicleSubtitle: String
    var taskTitle: String
    var urgencyLabel: String
    var dueDescription: String
    var overdueCount: Int
    var dueSoonCount: Int
    var updatedAt: Date

    static let placeholder = WidgetSnapshot(
        vehicleName: "RigLog",
        vehicleSubtitle: "Add an RV to get started",
        taskTitle: "No upcoming maintenance",
        urgencyLabel: "Ready",
        dueDescription: "Open RigLog to log service and set reminders.",
        overdueCount: 0,
        dueSoonCount: 0,
        updatedAt: Date(timeIntervalSince1970: 0)
    )

    static let emptyGarage = WidgetSnapshot(
        vehicleName: "RigLog",
        vehicleSubtitle: "Your RV garage is empty",
        taskTitle: "Add your first RV",
        urgencyLabel: "Get started",
        dueDescription: "Track roof seals, generator hours, and resale-ready history.",
        overdueCount: 0,
        dueSoonCount: 0,
        updatedAt: Date()
    )
}

enum WidgetSnapshotStore {
    static func save(_ snapshot: WidgetSnapshot) {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        guard let data = try? encoder.encode(snapshot) else { return }
        AppGroup.defaults.set(data, forKey: AppGroup.snapshotKey)
        if AppGroup.defaults !== UserDefaults.standard {
            UserDefaults.standard.set(data, forKey: AppGroup.snapshotKey)
        }
    }

    static func load() -> WidgetSnapshot {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        if let data = AppGroup.defaults.data(forKey: AppGroup.snapshotKey),
           let snapshot = try? decoder.decode(WidgetSnapshot.self, from: data) {
            return snapshot
        }
        if let data = UserDefaults.standard.data(forKey: AppGroup.snapshotKey),
           let snapshot = try? decoder.decode(WidgetSnapshot.self, from: data) {
            return snapshot
        }
        return .placeholder
    }
}
