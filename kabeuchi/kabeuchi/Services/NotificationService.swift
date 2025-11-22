//
//  NotificationService.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/10/04.
//

import Foundation
import UserNotifications

@MainActor
class NotificationService: ObservableObject {
    static let shared = NotificationService()

    private init() {}

    /// 通知権限をリクエスト
    func requestAuthorization() async -> Bool {
        do {
            let granted = try await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            print("🔔 通知権限: \(granted ? "許可" : "拒否")")
            return granted
        } catch {
            print("❌ 通知権限リクエスト失敗: \(error)")
            return false
        }
    }

    /// 通知権限の状態を確認
    func checkAuthorizationStatus() async -> UNAuthorizationStatus {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        return settings.authorizationStatus
    }

    /// コーチからの応答を通知
    func sendCoachResponse(_ message: String) {
        let content = UNMutableNotificationContent()
        content.title = "コーチ"
        content.body = message
        content.sound = .default
        content.badge = 1

        // すぐに通知を表示
        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ 通知送信失敗: \(error)")
            } else {
                print("✅ 通知送信成功: \(message)")
            }
        }
    }

    /// 録音完了通知
    func sendRecordingCompleted() {
        let content = UNMutableNotificationContent()
        content.title = "録音完了"
        content.body = "音声を処理中です..."
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ 通知送信失敗: \(error)")
            } else {
                print("✅ 録音完了通知送信")
            }
        }
    }

    /// 処理タイムアウト通知
    func sendProcessingTimeout() {
        let content = UNMutableNotificationContent()
        content.title = "処理中"
        content.body = "アプリを開いて確認してください"
        content.sound = .default

        let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 0.1, repeats: false)
        let request = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: trigger)

        UNUserNotificationCenter.current().add(request) { error in
            if let error = error {
                print("❌ 通知送信失敗: \(error)")
            } else {
                print("✅ タイムアウト通知送信")
            }
        }
    }

    /// バッジをクリア
    func clearBadge() {
        UNUserNotificationCenter.current().setBadgeCount(0)
    }
}
