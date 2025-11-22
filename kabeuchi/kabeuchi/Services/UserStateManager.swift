//
//  UserStateManager.swift
//  kabeuchi
//
//  ユーザー状態のグローバル管理（キャッシュ + API呼び出し最小化）
//

import Foundation
import Observation

@Observable
class UserStateManager {
    static let shared = UserStateManager()

    private(set) var userState: UserStateResponse?
    private(set) var isLoading = false
    private(set) var lastFetchedAt: Date?

    private init() {}

    /// アプリ起動時または初回アクセス時のみAPI呼び出し
    func fetchIfNeeded() async {
        // 既にデータがある場合はスキップ
        if userState != nil {
            print("📊 [UserStateManager] キャッシュを使用（API呼び出しなし）")
            return
        }

        await fetch()
    }

    /// 強制的にAPI呼び出し（サブスク状態変更時など）
    func fetch() async {
        guard !isLoading else { return }

        isLoading = true
        print("📊 [UserStateManager] API呼び出し開始")

        do {
            let state = try await KabeuchiAPIClient.shared.getUserState()
            await MainActor.run {
                self.userState = state
                self.lastFetchedAt = Date()
                self.isLoading = false
            }
            print("📊 [UserStateManager] API呼び出し成功: 残り\(state.freeTrialRemaining)回")
        } catch {
            await MainActor.run {
                self.isLoading = false
            }
            print("❌ [UserStateManager] API呼び出し失敗: \(error.localizedDescription)")
        }
    }

    /// 壁打ち成功時に usageInfo から状態を更新（API呼び出しなし）
    func updateFromUsageInfo(_ usageInfo: UsageInfo) {
        guard var currentState = userState else {
            print("⚠️ [UserStateManager] 初期状態がないため、usageInfo から更新できません")
            return
        }

        // usageInfo から最新の値を反映
        if usageInfo.limitType == "freeTrial" {
            currentState = UserStateResponse(
                freeTrialRemaining: usageInfo.remainingCount,
                freeTrialUsed: currentState.freeTrialUsed + 1, // 使用回数を増やす
                subscriptionStatus: currentState.subscriptionStatus,
                hasEverSubscribed: currentState.hasEverSubscribed,
                subscriptionExpiresAt: currentState.subscriptionExpiresAt,
                monthlyUsageCount: currentState.monthlyUsageCount,
                monthlyLimit: currentState.monthlyLimit,
                currentMonth: currentState.currentMonth,
                planVersion: currentState.planVersion
            )
        } else if usageInfo.limitType == "monthly" {
            currentState = UserStateResponse(
                freeTrialRemaining: currentState.freeTrialRemaining,
                freeTrialUsed: currentState.freeTrialUsed,
                subscriptionStatus: currentState.subscriptionStatus,
                hasEverSubscribed: currentState.hasEverSubscribed,
                subscriptionExpiresAt: currentState.subscriptionExpiresAt,
                monthlyUsageCount: currentState.monthlyLimit - usageInfo.remainingCount,
                monthlyLimit: currentState.monthlyLimit,
                currentMonth: currentState.currentMonth,
                planVersion: currentState.planVersion
            )
        }

        userState = currentState
        print("📊 [UserStateManager] usageInfo から更新: 残り\(usageInfo.remainingCount)回（API呼び出しなし）")
    }

    /// キャッシュをクリア（デバッグ用）
    func clearCache() {
        userState = nil
        lastFetchedAt = nil
        print("🗑️ [UserStateManager] キャッシュをクリア")
    }
}
