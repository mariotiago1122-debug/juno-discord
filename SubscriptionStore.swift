import Foundation
import Combine
import StoreKit

@MainActor
final class SubscriptionStore: ObservableObject {
    @Published private(set) var products: [Product] = []
    @Published private(set) var isPro = false
    @Published var message: String?

    // Create this product in App Store Connect and replace the identifier.
    private let productIDs = ["com.juno.gps.pro.monthly"]

    init() {
        Task {
            await loadProducts()
            await refreshEntitlements()
            await observeTransactions()
        }
    }

    func loadProducts() async {
        do { products = try await Product.products(for: productIDs) }
        catch { message = "Products could not be loaded: \(error.localizedDescription)" }
    }

    func purchasePro() async {
        guard let product = products.first else {
            message = "The subscription is not configured in App Store Connect yet."
            return
        }
        do {
            switch try await product.purchase() {
            case .success(let result):
                let transaction = try verified(result)
                await transaction.finish()
                await refreshEntitlements()
            case .pending: message = "Purchase is awaiting approval."
            case .userCancelled: break
            @unknown default: message = "Unknown purchase result."
            }
        } catch { message = "Purchase failed: \(error.localizedDescription)" }
    }

    func restore() async {
        do { try await AppStore.sync(); await refreshEntitlements() }
        catch { message = "Restore failed: \(error.localizedDescription)" }
    }

    func refreshEntitlements() async {
        var active = false
        for await result in Transaction.currentEntitlements {
            if let transaction = try? verified(result),
               productIDs.contains(transaction.productID),
               transaction.revocationDate == nil {
                active = true
            }
        }
        isPro = active
    }

    private func observeTransactions() async {
        for await result in Transaction.updates {
            if let transaction = try? verified(result) {
                await transaction.finish()
                await refreshEntitlements()
            }
        }
    }

    private func verified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .verified(let value): return value
        case .unverified: throw StoreError.unverified
        }
    }

    enum StoreError: Error { case unverified }
}
