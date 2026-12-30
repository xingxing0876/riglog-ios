import Foundation

enum RVType: String, CaseIterable, Codable, Identifiable, Sendable {
    case classA = "Class A"
    case classB = "Class B / Camper Van"
    case classC = "Class C"
    case travelTrailer = "Travel Trailer"
    case fifthWheel = "Fifth Wheel"
    case popUpTruckCamper = "Pop-Up / Truck Camper"
    case towVehicle = "Tow Vehicle / Toad"

    var id: String { rawValue }

    var symbolName: String {
        switch self {
        case .classA: return "bus.fill"
        case .classB: return "car.side.fill"
        case .classC: return "box.truck.fill"
        case .travelTrailer: return "truck.box.fill"
        case .fifthWheel: return "shippingbox.fill"
        case .popUpTruckCamper: return "tent.fill"
        case .towVehicle: return "car.fill"
        }
    }
}
