//
//  OpenAIService.swift
//  kabeuchi
//
//  GCPバックエンドを使用したOpenAI API呼び出し
//

import Foundation

class OpenAIService: ObservableObject {
    private let apiClient = KabeuchiAPIClient.shared

    // 短文の対話応答を生成（GCP Cloud Run経由）
    func generateResponse(_ text: String, conversationHistory: String = "", sessionId: String) async throws -> (reply: String, usageInfo: UsageInfo) {
        // Firebase認証を確認
        try await FirebaseService.shared.signInAnonymously()

        // Cloud Run APIを呼び出し
        let response = try await apiClient.getCoachComment(
            text: text,
            sessionId: sessionId,
            conversationHistory: conversationHistory.isEmpty ? nil : conversationHistory
        )

        // 利用状況をログ出力
        print("📊 [UsageInfo] 残り回数: \(response.usageInfo.remainingCount), タイプ: \(response.usageInfo.limitType)")
        if let resetDate = response.usageInfo.resetDate {
            print("📊 [UsageInfo] リセット日: \(resetDate)")
        }

        // UserStateManager を更新（API呼び出しなし）
        UserStateManager.shared.updateFromUsageInfo(response.usageInfo)

        return (reply: response.reply, usageInfo: response.usageInfo)
    }

    // 会話全体の長文要約を生成（GCP Cloud Run経由）
    func generateLongSummary(_ conversationText: String, sessionId: String) async throws -> String {
        // Firebase認証を確認
        try await FirebaseService.shared.signInAnonymously()

        // Cloud Run APIを呼び出し
        let response = try await apiClient.getSummary(
            conversationText: conversationText,
            sessionId: sessionId
        )

        return response.summary
    }
}