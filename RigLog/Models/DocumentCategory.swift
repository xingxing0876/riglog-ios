import Foundation

enum DocumentCategory: String, CaseIterable, Codable, Identifiable, Sendable {
    case insurance = "Insurance"
    case registration = "Registration"
    case roadsideAssistance = "Roadside Assistance"
    case ownersManual = "Owner's Manual"
    case warranty = "Warranty"
    case applianceSpec = "Appliance / Equipment Spec"
    case other = "Other"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .insurance: return "checkmark.shield.fill"
        case .registration: return "doc.text.fill"
        case .roadsideAssistance: return "phone.fill"
        case .ownersManual: return "book.closed.fill"
        case .warranty: return "rosette"
        case .applianceSpec: return "refrigerator.fill"
        case .other: return "folder.fill"
        }
    }

    var referencePlaceholder: String {
        switch self {
        case .insurance: return "Policy number"
        case .registration: return "Registration or plate number"
        case .roadsideAssistance: return "Roadside phone number"
        case .ownersManual: return "Manual or publication number"
        case .warranty: return "Warranty or claim number"
        case .applianceSpec: return "Model / serial number"
        case .other: return "Reference number"
        }
    }
}
