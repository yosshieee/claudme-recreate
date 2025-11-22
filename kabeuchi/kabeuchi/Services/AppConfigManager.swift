//
//  AppConfigManager.swift
//  kabeuchi
//
//  サーバー側設定を取得・キャッシュする管理クラス
//

import Foundation
import Observation

@Observable
class AppConfigManager {
    static let shared = AppConfigManager()

    // サーバー設定
    private(set) var freeTrialLimit: Int = 20  // デフォルト値
    private(set) var monthlyLimit: Int = 100   // デフォルト値
    private(set) var subscriptionPrice: Int = 0
    private(set) var subscriptionProductId: String = ""
    private(set) var planVersion: String = "v1"

    // 設定の取得状態
    private(set) var isLoaded: Bool = false
    private(set) var lastFetchDate: Date?

    private init() {}

    /// サーバー設定を取得してキャッシュ
    /// - Parameter forceRefresh: キャッシュを無視して強制的に再取得する場合はtrue
    func fetchConfig(forceRefresh: Bool = false) async throws {
        // 既に取得済みで強制更新でない場合はスキップ
        if isLoaded && !forceRefresh {
            print("📋 [AppConfigManager] 設定取得済みのためスキップ")
            return
        }

        print("📋 [AppConfigManager] サーバー設定を取得中...")

        do {
            let config = try await KabeuchiAPIClient.shared.getConfig()

            // 設定を更新
            self.freeTrialLimit = config.freeTrialCount
            self.monthlyLimit = config.monthlyLimit
            self.subscriptionPrice = config.subscriptionPrice
            self.subscriptionProductId = config.subscriptionProductId
            self.planVersion = config.planVersion
            self.isLoaded = true
            self.lastFetchDate = Date()

            print("📋 [AppConfigManager] 設定取得完了: 無料枠\(freeTrialLimit)回, 月間上限\(monthlyLimit)回, サブスク価格¥\(subscriptionPrice), 商品ID:\(subscriptionProductId), プランバージョン\(planVersion)")
        } catch {
            print("⚠️ [AppConfigManager] 設定取得失敗: \(error.localizedDescription)")
            // エラーの場合はデフォルト値を使用
            throw error
        }
    }

    /// 設定をリセット（テスト用）
    func reset() {
        self.freeTrialLimit = 20
        self.monthlyLimit = 100
        self.subscriptionPrice = 0
        self.subscriptionProductId = ""
        self.planVersion = "v1"
        self.isLoaded = false
        self.lastFetchDate = nil
        print("📋 [AppConfigManager] 設定をリセット")
    }
}
