import Foundation
import Combine
import StoreKit

/// StoreKit 2 wrapper for the single $0.99 lifetime unlock.
@MainActor
final class StoreManager: ObservableObject {
    static let shared = StoreManager()

    static let proLifetimeProductID = "com.qgg.snapbox.pro.lifetime"

    @Published private(set) var isPro: Bool = false
    @Published private(set) var proProduct: Product? = nil
    @Published var isPurchasing: Bool = false
    @Published var errorMessage: String? = nil

    private var transactionListener: Task<Void, Never>? = nil

    init() {
        transactionListener = listenForTransactions()
        Task {
            await loadProducts()
            await updatePurchasedStatus()
        }
    }

    func loadProducts() async {
        do {
            let products = try await Product.products(for: [Self.proLifetimeProductID])
            proProduct = products.first(where: { $0.id == Self.proLifetimeProductID })
        } catch {
            errorMessage = L10n.f("加载内购商品失败：%@", error.localizedDescription)
        }
    }

    var displayPrice: String {
        proProduct?.displayPrice ?? "$0.99"
    }

    func purchasePro() async -> Bool {
        if proProduct == nil {
            await loadProducts()
        }
        guard let product = proProduct else {
            errorMessage = L10n.t("未能找到终身版商品信息，请稍后再试")
            return false
        }
        isPurchasing = true
        defer { isPurchasing = false }

        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                let transaction = try Self.checkVerified(verification)
                await transaction.finish()
                isPro = true
                errorMessage = nil
                return true
            case .userCancelled:
                return false
            case .pending:
                errorMessage = L10n.t("购买正在等待确认，稍后会自动解锁")
                return false
            @unknown default:
                return false
            }
        } catch {
            errorMessage = L10n.f("购买失败：%@", error.localizedDescription)
            return false
        }
    }

    func restorePurchases() async {
        isPurchasing = true
        defer { isPurchasing = false }
        do {
            try await AppStore.sync()
            await updatePurchasedStatus()
        } catch {
            errorMessage = L10n.f("恢复购买失败：%@", error.localizedDescription)
        }
    }

    func updatePurchasedStatus() async {
        var purchased = false
        for await result in Transaction.currentEntitlements {
            guard let transaction = try? Self.checkVerified(result) else { continue }
            if transaction.productID == Self.proLifetimeProductID {
                purchased = true
                break
            }
        }
        isPro = purchased
    }

    private func listenForTransactions() -> Task<Void, Never> {
        Task {
            for await result in Transaction.updates {
                guard let transaction = try? Self.checkVerified(result) else { continue }
                await transaction.finish()
                await self.updatePurchasedStatus()
            }
        }
    }

    nonisolated private static func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            throw error
        case .verified(let safe):
            return safe
        }
    }
}
