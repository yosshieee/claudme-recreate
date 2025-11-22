//
//  ContentView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI
import SwiftData

struct ContentView: View {
    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.modelContext) private var modelContext

    @StateObject private var sessionManager = SessionManager()
    @State private var showAccountReminder = false
    @State private var reminderViewModel: AccountReminderViewModel?

    var body: some View {
        TabView(selection: $sessionManager.selectedTab) {
            ThinkingListView()
                .tabItem {
                    Image(systemName: "list.bullet")
                    Text("一覧")
                }
                .tag(0)
                .environmentObject(sessionManager)

            ThinkingMainView()
                .tabItem {
                    Image(systemName: "lightbulb.fill")
                    Text("壁打ち")
                }
                .tag(1)
                .environmentObject(sessionManager)

            MenuView()
                .tabItem {
                    Image(systemName: "line.horizontal.3")
                    Text("メニュー")
                }
                .tag(2)
        }
        .accentColor(.blue)
        .sheet(isPresented: $showAccountReminder) {
            if let viewModel = reminderViewModel {
                AccountReminderModal(onDismiss: {
                    viewModel.dismissReminder()
                })
            }
        }
        .onChange(of: scenePhase) { oldPhase, newPhase in
            if newPhase == .active {
                checkAndShowReminder()
            }
        }
        .onAppear {
            // ViewModelの初期化
            let repository = UserProfileRepository(modelContext: modelContext)
            reminderViewModel = AccountReminderViewModel(
                userStateManager: UserStateManager.shared,
                userProfileRepository: repository
            )
        }
    }

    // MARK: - Private Methods

    private func checkAndShowReminder() {
        guard let viewModel = reminderViewModel else { return }

        // リマインダー表示条件をチェック
        if viewModel.shouldShowReminder() {
            showAccountReminder = true
        }
    }
}

#Preview {
    ContentView()
}