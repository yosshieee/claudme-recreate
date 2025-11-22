//
//  Models.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import Foundation
import SwiftData

// チャットメッセージモデル（表示用）
struct ChatMessage: Identifiable {
    let id = UUID()
    let content: String
    let type: MessageType
    let timestamp: Date

    enum MessageType {
        case userVoice      // ユーザーの音声入力
        case aiResponse     // AIの短文応答（対話形式）
        case aiSummary      // AI要約（廃止予定）
        case system         // システムメッセージ
    }
}

// 壁打ち履歴保存用モデル（SwiftData）
@Model
final class ThinkingHistory {
    @Attribute(.unique) var id: UUID
    var conversation: String  // 壁打ちの会話内容（全文）
    var summary: String       // 要約
    var createdAt: Date       // 実施日時

    init(id: UUID = UUID(), conversation: String, summary: String, createdAt: Date = Date()) {
        self.id = id
        self.conversation = conversation
        self.summary = summary
        self.createdAt = createdAt
    }

    // 表示用のタイトルを生成
    var title: String {
        if summary.isEmpty {
            // 要約が空の場合は会話の最初の20文字を使用
            let content = conversation.prefix(20)
            return content.isEmpty ? "無題" : String(content) + (conversation.count > 20 ? "..." : "")
        } else {
            // 要約の最初の30文字を使用
            let content = summary.prefix(30)
            return String(content) + (summary.count > 30 ? "..." : "")
        }
    }

    // 日付フォーマット
    var formattedDate: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy/MM/dd HH:mm"
        return formatter.string(from: createdAt)
    }
}