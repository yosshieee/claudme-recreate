//
//  SubscriptionManager.swift
//  kabeuchi
//
//  StoreKit 2を使用したサブスクリプション管理
//

import Foundation
import StoreKit

@Observable
class SubscriptionManager {
    static let shared = SubscriptionManager()

    // MARK: - Properties

    /// 利用可能な商品リスト
    private(set) var availableProducts: [Product] = []

    /// 現在のサブスクリプション状態
    private(set) var subscriptionStatus: SubscriptionStatus = .none

    /// サブスク期限日
    private(set) var expirationDate: Date?

    /// オリジナルトランザクションID
    private(set) var originalTransactionId: String?

    /// トランザクション監視タスク
    private var transactionUpdateTask: Task<Void, Never>?

    /// 商品ID（appConfigから取得）
    private var productId: String {
        AppConfigManager.shared.subscriptionProductId
    }

    // MARK: - Subscription Status

    enum SubscriptionStatus: String {
        case none = "none"
        case active = "active"
        case expired = "expired"
        case gracePeriod = "grace_period"
    }

    // MARK: - Initialization

    private init() {
        print("[SubscriptionManager] Initialized")
    }

    // MARK: - Public Methods

    /// StoreKit監視を開始
    func startObserving() async {
        // トランザクション更新を監視
        transactionUpdateTask = Task {
            await observeTransactionUpdates()
        }

        // 商品情報を読み込み
        await loadProducts()

        print("[SubscriptionManager] Started observing transactions")
    }

    /// 監視を停止
    func stopObserving() {
        transactionUpdateTask?.cancel()
        transactionUpdateTask = nil
        print("[SubscriptionManager] Stopped observing transactions")
    }

    /// 商品情報を読み込み
    func loadProducts() async {
        print("[SubscriptionManager] Loading products with ID: '\(productId)'")

        guard !productId.isEmpty else {
            print("[SubscriptionManager] ❌ Product ID is empty! Cannot load products.")
            return
        }

        do {
            // App Store Connectから商品情報を取得
            let products = try await Product.products(for: [productId])

            await MainActor.run {
                self.availableProducts = products
                print("[SubscriptionManager] Loaded \(products.count) product(s)")

                if let product = products.first {
                    print("[SubscriptionManager] Product: \(product.displayName), Price: \(product.displayPrice)")
                }
            }
        } catch {
            print("[SubscriptionManager] Failed to load products: \(error)")
        }
    }

    /// サブスクを購入
    func purchase(product: Product) async throws -> Transaction? {
        print("[SubscriptionManager] Starting purchase for: \(product.id)")

        // 購入処理
        let result = try await product.purchase()

        switch result {
        case .success(let verification):
            // トランザクション検証
            let transaction = try checkVerified(verification)

            // トランザクション完了
            await transaction.finish()

            print("[SubscriptionManager] Purchase successful: \(transaction.id)")

            // サブスク状態を更新
            await checkSubscriptionStatus()

            // サーバーに同期
            await syncToServer()

            return transaction

        case .userCancelled:
            print("[SubscriptionManager] User cancelled purchase")
            return nil

        case .pending:
            print("[SubscriptionManager] Purchase pending (e.g., Ask to Buy)")
            return nil

        @unknown default:
            print("[SubscriptionManager] Unknown purchase result")
            return nil
        }
    }

    /// サブスクリプション状態を確認
    @MainActor
    @discardableResult
    func checkSubscriptionStatus() async -> SubscriptionStatus {
        var foundStatus: SubscriptionStatus = .none
        var foundExpirationDate: Date?
        var foundOriginalTransactionId: String?

        // 現在の有効なトランザクションをチェック
        for await result in Transaction.currentEntitlements {
            guard case .verified(let transaction) = result else {
                print("[SubscriptionManager] Unverified transaction found")
                continue
            }

            // 対象商品のトランザクションか確認
            if transaction.productID == productId {
                print("[SubscriptionManager] Found transaction for product: \(productId)")
                print("[SubscriptionManager] Original Transaction ID: \(transaction.originalID)")

                foundOriginalTransactionId = String(transaction.originalID)

                // 期限日を確認
                if let expiresDate = transaction.expirationDate {
                    foundExpirationDate = expiresDate

                    let now = Date()
                    if expiresDate > now {
                        foundStatus = .active
                        print("[SubscriptionManager] Subscription is ACTIVE, expires at: \(expiresDate)")
                    } else {
                        foundStatus = .expired
                        print("[SubscriptionManager] Subscription EXPIRED at: \(expiresDate)")
                    }
                } else {
                    // 期限なし（永続的なサブスクの場合、通常は期限がある）
                    foundStatus = .active
                    print("[SubscriptionManager] Subscription is ACTIVE (no expiration)")
                }
            }
        }

        // 状態を更新
        self.subscriptionStatus = foundStatus
        self.expirationDate = foundExpirationDate
        self.originalTransactionId = foundOriginalTransactionId

        print("[SubscriptionManager] Status updated: \(foundStatus.rawValue)")

        return foundStatus
    }

    /// サーバーに状態を同期
    func syncToServer() async {
        let status = subscriptionStatus.rawValue
        let expiresAt = expirationDate?.ISO8601Format()
        let transactionId = originalTransactionId

        print("[SubscriptionManager] Syncing to server: status=\(status), expiresAt=\(expiresAt ?? "nil")")

        do {
            try await KabeuchiAPIClient.shared.updateSubscriptionStatus(
                status: status,
                expiresAt: expiresAt,
                originalTransactionId: transactionId
            )
            print("[SubscriptionManager] Server sync successful")
        } catch {
            print("[SubscriptionManager] Server sync failed: \(error)")
        }
    }

    /// リストア処理（既存の購入を復元）
    func restore() async {
        print("[SubscriptionManager] Restoring purchases...")

        // AppStoreから最新の状態を取得
        try? await AppStore.sync()

        // サブスク状態を確認
        await checkSubscriptionStatus()

        // サーバーに同期
        await syncToServer()

        print("[SubscriptionManager] Restore completed")
    }

    // MARK: - Private Methods

    /// トランザクション更新を監視
    private func observeTransactionUpdates() async {
        for await result in Transaction.updates {
            guard case .verified(let transaction) = result else {
                print("[SubscriptionManager] Unverified transaction update")
                continue
            }

            print("[SubscriptionManager] Transaction updated: \(transaction.id)")

            // トランザクション完了
            await transaction.finish()

            // サブスク状態を再確認
            await checkSubscriptionStatus()

            // サーバーに同期
            await syncToServer()
        }
    }

    /// トランザクション検証
    private func checkVerified<T>(_ result: VerificationResult<T>) throws -> T {
        switch result {
        case .unverified(_, let error):
            // 検証失敗
            print("[SubscriptionManager] Verification failed: \(error)")
            throw SubscriptionError.verificationFailed

        case .verified(let safe):
            // 検証成功
            return safe
        }
    }
}

// MARK: - Errors

enum SubscriptionError: Error, LocalizedError {
    case verificationFailed
    case productNotFound
    case purchaseFailed

    var errorDescription: String? {
        switch self {
        case .verificationFailed:
            return "トランザクションの検証に失敗しました"
        case .productNotFound:
            return "商品が見つかりませんでした"
        case .purchaseFailed:
            return "購入に失敗しました"
        }
    }
}
