//
//  ManageSubscriptionsView.swift
//  kabeuchi
//
//  サブスクリプション管理画面
//

import SwiftUI
import StoreKit

struct ManageSubscriptionsView: View {
    @Environment(\.dismiss) var dismiss
    @Environment(\.openURL) var openURL

    var body: some View {
        NavigationView {
            List {
                Section {
                    Button {
                        openManageSubscriptions()
                    } label: {
                        HStack {
                            Image(systemName: "arrow.up.forward.app")
                                .foregroundColor(.blue)
                            Text("App Storeでサブスクを管理")
                                .foregroundColor(.primary)
                        }
                    }
                }

                Section {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("サブスクリプション管理について")
                            .font(.headline)

                        Text("App Storeの設定から、サブスクリプションの更新設定や解約を行うことができます。")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.vertical, 8)
                }
            }
            .navigationTitle("サブスク管理")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
        }
    }

    private func openManageSubscriptions() {
        // iOS 15以降でサポートされているサブスク管理画面を開く
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene {
            Task {
                do {
                    try await AppStore.showManageSubscriptions(in: scene)
                } catch {
                    print("[ManageSubscriptionsView] Failed to open manage subscriptions: \(error)")
                    // フォールバック: 設定アプリを開く
                    if let url = URL(string: "https://apps.apple.com/account/subscriptions") {
                        openURL(url)
                    }
                }
            }
        }
    }
}

#Preview {
    ManageSubscriptionsView()
}
