import Foundation

enum MaintenanceCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case roofSeals = "Roof & Seals"
    case engineChassis = "Engine & Chassis"
    case generator = "Generator"
    case tiresBrakes = "Tires & Brakes"
    case plumbingWater = "Plumbing & Water"
    case hvacPropane = "HVAC & Propane"
    case batteriesSolar = "Batteries & Solar"
    case appliances = "Appliances"
    case winterization = "Winterization"
    case exteriorAwning = "Exterior & Awning"
    case other = "Other"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .roofSeals: return "house.fill"
        case .engineChassis: return "engine.combustion.fill"
        case .generator: return "bolt.fill"
        case .tiresBrakes: return "circle.circle.fill"
        case .plumbingWater: return "drop.fill"
        case .hvacPropane: return "flame.fill"
        case .batteriesSolar: return "battery.100.bolt"
        case .appliances: return "refrigerator.fill"
        case .winterization: return "snowflake"
        case .exteriorAwning: return "sun.max.fill"
        case .other: return "wrench.and.screwdriver.fill"
        }
    }
}
