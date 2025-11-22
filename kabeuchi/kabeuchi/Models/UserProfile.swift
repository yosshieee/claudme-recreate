//
//  UserProfile.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/10/04.
//

import Foundation
import SwiftData

@Model
final class UserProfile {
    // ローカルで生成されるユニークID
    @Attribute(.unique) var id: String

    // ニックネーム
    var nickname: String

    // Firestoreとの同期用フィールド
    var firestoreId: String?
    var lastSyncedAt: Date?
    var needsSync: Bool

    // アカウント登録リマインダー
    var lastDismissedReminderAt: Date?

    // 使用回数警告履歴
    var lastWarning80ShownAt: Date?
    var lastWarning95ShownAt: Date?

    // タイムスタンプ
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        nickname: String = "",
        firestoreId: String? = nil,
        lastSyncedAt: Date? = nil,
        needsSync: Bool = true,
        lastDismissedReminderAt: Date? = nil,
        lastWarning80ShownAt: Date? = nil,
        lastWarning95ShownAt: Date? = nil,
        createdAt: Date = Date(),
        updatedAt: Date = Date()
    ) {
        self.id = id
        self.nickname = nickname
        self.firestoreId = firestoreId
        self.lastSyncedAt = lastSyncedAt
        self.needsSync = needsSync
        self.lastDismissedReminderAt = lastDismissedReminderAt
        self.lastWarning80ShownAt = lastWarning80ShownAt
        self.lastWarning95ShownAt = lastWarning95ShownAt
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    /// ニックネームを更新し、同期フラグを立てる
    func updateNickname(_ newNickname: String) {
        self.nickname = newNickname
        self.updatedAt = Date()
        self.needsSync = true
    }

    /// Firestoreとの同期完了をマークする
    func markAsSynced(firestoreId: String) {
        self.firestoreId = firestoreId
        self.lastSyncedAt = Date()
        self.needsSync = false
    }

    /// アカウント登録リマインダーを「後で」で閉じた日時を記録
    func dismissReminder() {
        self.lastDismissedReminderAt = Date()
        self.updatedAt = Date()
    }

    /// 80回警告を表示した日時を記録
    func markWarning80Shown() {
        self.lastWarning80ShownAt = Date()
        self.updatedAt = Date()
    }

    /// 95回警告を表示した日時を記録
    func markWarning95Shown() {
        self.lastWarning95ShownAt = Date()
        self.updatedAt = Date()
    }
}
