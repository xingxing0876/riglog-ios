import Foundation

enum DistanceUnit: String, CaseIterable, Codable, Identifiable, Sendable {
    case miles
    case kilometers

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .miles: return "Miles"
        case .kilometers: return "Kilometers"
        }
    }

    var abbreviation: String {
        switch self {
        case .miles: return "mi"
        case .kilometers: return "km"
        }
    }

    /// Due-soon window from the product spec (500 miles), converted when the RV uses kilometers.
    var dueSoonThreshold: Double {
        switch self {
        case .miles: return 500
        case .kilometers: return 804.672
        }
    }

    func convertedDistance(_ value: Double, to other: DistanceUnit) -> Double {
        guard self != other else { return value }
        switch (self, other) {
        case (.miles, .kilometers): return value * 1.609344
        case (.kilometers, .miles): return value / 1.609344
        default: return value
        }
    }
}
