import Foundation

enum ProAccess {
    static let freeVehicleLimit = 1
    static let productID = "com.riglog.app.pro"
    static let fallbackPrice = "$12.99"

    static func canAddVehicle(currentCount: Int, isPro: Bool) -> Bool {
        isPro || currentCount < freeVehicleLimit
    }

    static func requiresPaywallToAddVehicle(currentCount: Int, isPro: Bool) -> Bool {
        !canAddVehicle(currentCount: currentCount, isPro: isPro)
    }
}
