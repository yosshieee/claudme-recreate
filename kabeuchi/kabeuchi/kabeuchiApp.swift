//
//  kabeuchiApp.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI
import SwiftData
import FirebaseCore

@main
struct kabeuchiApp: App {
    // Firebase初期化
    init() {
        FirebaseApp.configure()
    }

    // 統合されたモデルコンテナ（UserProfile と ThinkingHistory を両方管理）
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            Item.self,
            UserProfile.self,
            ThinkingHistory.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .task {
                    // AppConfig読み込み
                    try? await AppConfigManager.shared.fetchConfig()

                    // StoreKit監視開始
                    await SubscriptionManager.shared.startObserving()

                    // サブスク状態確認
                    await SubscriptionManager.shared.checkSubscriptionStatus()

                    // サーバーに同期
                    await SubscriptionManager.shared.syncToServer()
                }
        }
        .modelContainer(sharedModelContainer)
    }
}
