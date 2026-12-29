import Foundation
import Observation
import StoreKit

enum StoreError: LocalizedError {
    case failedVerification
    case productUnavailable

    var errorDescription: String? {
        switch self {
        case .failedVerification:
            return "The App Store could not verify this purchase."
        case .productUnavailable:
            return "RigLog Pro is unavailable right now. Try Restore Purchases."
        }
    }
}

@MainActor
@Observable
final class StoreManager {
    static let proProductID = ProAccess.productID

    private(set) var product: Product?
    private(set) var isPro = false
    private(set) var isLoading = false
    private(set) var purchaseInFlight = false
    var errorMessage: String?
    var statusMessage: String?

    private var updatesTask: Task<Void, Never>?

    init() {
        updatesTask = Task { [weak self] in
            await self?.listenForTransactions()
        }
        Task { [weak self] in
            await self?.refresh()
        }
    }

    var displayPrice: String {
        product?.displayPrice ?? ProAccess.fallbackPrice
    }

    func refresh() async {
        await loadProducts()
        await updateEntitlements()
    }

    func loadProducts() async {
        isLoading = true
        defer { isLoading = false }
        errorMessage = nil
        do {
            let products = try await Product.products(for: [Self.proProductID])
            product = products.first
            if product == nil {
                errorMessage = "RigLog Pro pricing could not be loaded. Check your connection and try again."
            }
        } catch {
            product = nil
            errorMessage = error.localizedDescription
        }
    }

    func purchase() async {
        errorMessage = nil
        statusMessage = nil
        guard let product else {
            errorMessage = StoreError.productUnavailable.localizedDescription
            await refresh()
            return
        }

        purchaseInFlight = true
        defer { purchaseInFlight = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try checkVerified(verification)
                await updateEntitlements()
                await transaction.finish()
                if isPro {
                    statusMessage = "RigLog Pro is unlocked. Thank you for supporting indie development."
                }
            case .userCancelled:
                break
            case .pending:
                statusMessage = "Purchase is pending approval."
            @unknown default:
                break
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    func restore() async {
        errorMessage = nil
        statusMessage = nil
        purchaseInFlight = true
        defer { purchaseInFlight = false }
        do {
            try await AppStore.sync()
            await updateEntitlements()
            if isPro {
                statusMessage = "RigLog Pro has been restored."
            } else {
                errorMessage = "No previous RigLog Pro purchase was found for this Apple ID."
            }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    private func listenForTransactions() async {
        for await update in Transaction.updates {
            do {
                let transaction = try checkVerified(update)
                await updateEntitlements()
                await transaction.finish()
            } catch {
                continue
            }
        }
    }

    private func updateEntitlements() async {
        var entitled = false
        for await entitlement in Transaction.currentEntitlements {
            guard let transaction = try? checkVerified(entitlement) else { continue }
            if transaction.productID == Self.proProductID, transaction.revocationDate == nil {
                entitled = true
            }
        }
        isPro = entitled
    }

    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified:
            throw StoreError.failedVerification
        case .verified(let safe):
            return safe
        }
    }
}
