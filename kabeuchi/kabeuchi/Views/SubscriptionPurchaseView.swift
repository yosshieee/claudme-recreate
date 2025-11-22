//
//  SubscriptionPurchaseView.swift
//  kabeuchi
//
//  サブスクリプション購入画面
//

import SwiftUI
import StoreKit

struct SubscriptionPurchaseView: View {
    @Environment(\.dismiss) var dismiss
    @State private var isPurchasing = false
    @State private var errorMessage: String?
    @State private var showSuccessMessage = false

    private var subscriptionManager: SubscriptionManager {
        SubscriptionManager.shared
    }

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 32) {
                    // ヘッダー
                    VStack(spacing: 16) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.yellow)
                            .shadow(color: .orange.opacity(0.3), radius: 10)

                        Text("Kabeuchi Premium")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("思考整理を無制限に")
                            .font(.title3)
                            .foregroundColor(.secondary)
                    }
                    .padding(.top, 32)

                    // 機能リスト
                    VStack(alignment: .leading, spacing: 20) {
                        FeatureRow(
                            icon: "checkmark.circle.fill",
                            title: "月100回まで利用可能",
                            description: "毎月100回の壁打ちセッション"
                        )

                        FeatureRow(
                            icon: "arrow.clockwise.circle.fill",
                            title: "毎月1日に自動リセット",
                            description: "使い切っても翌月1日に復活"
                        )

                        FeatureRow(
                            icon: "icloud.circle.fill",
                            title: "全機能が使い放題",
                            description: "AI要約・履歴保存・同期機能"
                        )
                    }
                    .padding(.horizontal, 24)

                    // 商品情報
                    if let product = subscriptionManager.availableProducts.first {
                        VStack(spacing: 16) {
                            // 価格表示
                            VStack(spacing: 8) {
                                Text(product.displayPrice)
                                    .font(.system(size: 48, weight: .bold))
                                Text("/ 月")
                                    .font(.title3)
                                    .foregroundColor(.secondary)
                            }
                            .padding(.vertical, 24)
                            .frame(maxWidth: .infinity)
                            .background(
                                RoundedRectangle(cornerRadius: 16)
                                    .fill(Color(.systemGray6))
                            )

                            // 購入ボタン
                            Button {
                                Task {
                                    await purchaseSubscription(product: product)
                                }
                            } label: {
                                if isPurchasing {
                                    ProgressView()
                                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                } else {
                                    Text("サブスクを開始する")
                                        .font(.headline)
                                        .frame(maxWidth: .infinity)
                                        .padding()
                                        .background(Color.blue)
                                        .foregroundColor(.white)
                                        .cornerRadius(12)
                                }
                            }
                            .disabled(isPurchasing)

                            // エラーメッセージ
                            if let errorMessage = errorMessage {
                                Text(errorMessage)
                                    .font(.caption)
                                    .foregroundColor(.red)
                                    .multilineTextAlignment(.center)
                            }

                            // リストアボタン
                            Button {
                                Task {
                                    await restorePurchases()
                                }
                            } label: {
                                Text("購入を復元")
                                    .font(.subheadline)
                                    .foregroundColor(.blue)
                            }
                            .disabled(isPurchasing)
                        }
                        .padding(.horizontal, 24)
                    } else {
                        // 商品読み込み中
                        VStack(spacing: 16) {
                            ProgressView()
                            Text("商品情報を読み込み中...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                        }
                        .padding(.vertical, 32)
                    }

                    // 注意事項
                    VStack(alignment: .leading, spacing: 8) {
                        Text("注意事項")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(.secondary)

                        Text("• 購入後、Apple IDに自動的に課金されます")
                        Text("• 自動更新されます（設定からいつでも解約可能）")
                        Text("• 解約後も期限まで利用可能です")
                    }
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 24)
                    .padding(.bottom, 32)
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
            .alert("購入完了", isPresented: $showSuccessMessage) {
                Button("OK") {
                    dismiss()
                }
            } message: {
                Text("サブスクリプションの購入が完了しました。\n月100回まで壁打ちをご利用いただけます。")
            }
        }
    }

    // MARK: - Private Methods

    private func purchaseSubscription(product: Product) async {
        isPurchasing = true
        errorMessage = nil

        do {
            let transaction = try await subscriptionManager.purchase(product: product)

            if transaction != nil {
                // 購入成功
                showSuccessMessage = true
                print("[SubscriptionPurchaseView] Purchase successful")
            } else {
                // ユーザーがキャンセルまたは保留中
                print("[SubscriptionPurchaseView] Purchase cancelled or pending")
            }
        } catch {
            // エラー処理
            errorMessage = "購入に失敗しました: \(error.localizedDescription)"
            print("[SubscriptionPurchaseView] Purchase error: \(error)")
        }

        isPurchasing = false
    }

    private func restorePurchases() async {
        isPurchasing = true
        errorMessage = nil

        await subscriptionManager.restore()

        if subscriptionManager.subscriptionStatus == .active {
            showSuccessMessage = true
            print("[SubscriptionPurchaseView] Restore successful")
        } else {
            errorMessage = "復元できる購入が見つかりませんでした"
            print("[SubscriptionPurchaseView] No purchases to restore")
        }

        isPurchasing = false
    }
}

// MARK: - Feature Row

struct FeatureRow: View {
    let icon: String
    let title: String
    let description: String

    var body: some View {
        HStack(alignment: .top, spacing: 16) {
            Image(systemName: icon)
                .font(.system(size: 24))
                .foregroundColor(.blue)
                .frame(width: 32)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(description)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
    }
}

#Preview {
    SubscriptionPurchaseView()
}
