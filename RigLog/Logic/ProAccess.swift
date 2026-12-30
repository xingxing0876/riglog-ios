import Foundation

enum ProAccess {
    static let freeVehicleLimit = 1
    static let freeDocumentLimit = 3
    static let productID = "com.riglog.app.pro"
    static let fallbackPrice = "$12.99"

    static func canAddVehicle(currentCount: Int, isPro: Bool) -> Bool {
        isPro || currentCount < freeVehicleLimit
    }

    static func requiresPaywallToAddVehicle(currentCount: Int, isPro: Bool) -> Bool {
        !canAddVehicle(currentCount: currentCount, isPro: isPro)
    }

    static func canAddDocument(currentCount: Int, isPro: Bool) -> Bool {
        isPro || currentCount < freeDocumentLimit
    }

    static func requiresPaywallToAddDocument(currentCount: Int, isPro: Bool) -> Bool {
        !canAddDocument(currentCount: currentCount, isPro: isPro)
    }

    static func billableVehicleCount(_ vehicles: [Vehicle]) -> Int {
        vehicles.filter { !$0.isSampleVehicle }.count
    }

    static func billableDocumentCount(_ documents: [RigDocument]) -> Int {
        documents.filter { document in
            guard let vehicle = document.vehicle else { return true }
            return !vehicle.isSampleVehicle
        }.count
    }
}
