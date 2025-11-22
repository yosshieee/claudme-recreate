//
//  AccountReminderViewModel.swift
//  kabeuchi
//
//  アカウント登録リマインダーのビジネスロジック
//

import Foundation
import FirebaseAuth
import Observation

@Observable
@MainActor
class AccountReminderViewModel {
    // MARK: - Constants

    /// リマインダー表示の累積使用回数しきい値
    private static let usageThreshold = 40

    // MARK: - Dependencies

    private let userStateManager: UserStateManager
    private let userProfileRepository: UserProfileRepository

    // MARK: - Initialization

    init(userStateManager: UserStateManager, userProfileRepository: UserProfileRepository) {
        self.userStateManager = userStateManager
        self.userProfileRepository = userProfileRepository
    }

    // MARK: - Public Methods

    /// リマインダーを表示すべきか判定
    func shouldShowReminder() -> Bool {
        // 1. メールアドレス登録済みならfalse
        guard let currentUser = Auth.auth().currentUser, currentUser.isAnonymous else {
            print("📢 [AccountReminder] メール登録済みユーザー - リマインド不要")
            return false
        }

        // 2. ユーザー状態が取得できていない場合はfalse
        guard let userState = userStateManager.userState else {
            print("📢 [AccountReminder] ユーザー状態未取得 - リマインド保留")
            return false
        }

        // 3. 累積使用回数が閾値以下ならfalse
        let usageCount = userState.freeTrialUsed + userState.monthlyUsageCount
        guard usageCount > Self.usageThreshold else {
            print("📢 [AccountReminder] 使用回数不足 (\(usageCount)/\(Self.usageThreshold)) - リマインド不要")
            return false
        }

        // 4. UserProfileを取得
        guard let profile = try? userProfileRepository.getCurrentProfile() else {
            print("📢 [AccountReminder] UserProfile取得失敗 - リマインド保留")
            return false
        }

        // 5. 当日中に既に閉じていたらfalse
        if let lastDismissed = profile.lastDismissedReminderAt,
           Calendar.current.isDateInToday(lastDismissed) {
            print("📢 [AccountReminder] 本日既に表示済み - リマインド不要")
            return false
        }

        print("✅ [AccountReminder] リマインド表示条件を満たしました（使用回数: \(usageCount)）")
        return true
    }

    /// リマインダーを「後で」で閉じる
    func dismissReminder() {
        do {
            try userProfileRepository.dismissReminder()
            print("✅ [AccountReminder] リマインダー閉じた日時を記録しました")
        } catch {
            print("❌ [AccountReminder] リマインダー記録失敗: \(error.localizedDescription)")
        }
    }
}
