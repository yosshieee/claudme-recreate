//
//  SessionManager.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import Foundation
import SwiftUI

// セッション管理クラス
@MainActor
class SessionManager: ObservableObject {
    @Published var selectedTab: Int = 1
    @Published var shouldResumeSession: Bool = false
    @Published var resumeHistory: ThinkingHistory?

    // 会話を再開
    func resumeConversation(from history: ThinkingHistory) {
        self.resumeHistory = history
        self.shouldResumeSession = true
        self.selectedTab = 1  // 壁打ちタブに切り替え
    }

    // セッション再開完了
    func clearResumeState() {
        self.shouldResumeSession = false
        self.resumeHistory = nil
    }
}
