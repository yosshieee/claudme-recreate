//
//  ThinkingHistoryRepository.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import Foundation
import SwiftData

@MainActor
class ThinkingHistoryRepository: ObservableObject {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    /// 新しい壁打ち履歴を保存
    func saveHistory(conversation: String, summary: String) throws -> ThinkingHistory {
        let history = ThinkingHistory(
            conversation: conversation,
            summary: summary,
            createdAt: Date()
        )
        modelContext.insert(history)
        try modelContext.save()
        print("✅ 壁打ち履歴を保存しました: \(history.id)")
        return history
    }

    /// 既存の履歴を更新
    func updateHistory(_ history: ThinkingHistory, conversation: String, summary: String) throws {
        history.conversation = conversation
        history.summary = summary
        try modelContext.save()
        print("🔄 壁打ち履歴を更新しました: \(history.id)")
    }

    /// 全ての履歴を取得（新しい順）
    func fetchAllHistories() throws -> [ThinkingHistory] {
        let descriptor = FetchDescriptor<ThinkingHistory>(
            sortBy: [SortDescriptor(\.createdAt, order: .reverse)]
        )
        return try modelContext.fetch(descriptor)
    }

    /// 履歴を削除
    func deleteHistory(_ history: ThinkingHistory) throws {
        modelContext.delete(history)
        try modelContext.save()
        print("🗑️ 壁打ち履歴を削除しました: \(history.id)")
    }
}
