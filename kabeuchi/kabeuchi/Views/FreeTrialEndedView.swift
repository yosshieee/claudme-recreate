//
//  FreeTrialEndedView.swift
//  kabeuchi
//
//  利用上限到達時の警告シート
//

import SwiftUI

struct FreeTrialEndedView: View {
    let errorType: UsageLimitError
    @Environment(\.dismiss) private var dismiss
    @State private var showSubscriptionView = false
    @State private var subscriptionCompleted = false

    var body: some View {
        VStack(spacing: 24) {
            // アイコン
            Image(systemName: iconName)
                .font(.system(size: 60))
                .foregroundColor(iconColor)
                .padding(.top, 40)

            // タイトル
            Text(title)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            // メッセージ
            Text(message)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)

            Spacer()

            // アクションボタン
            VStack(spacing: 12) {
                if case .monthlyLimitReached = errorType {
                    // 月間上限の場合は「OK」ボタンのみ
                    Button(action: {
                        dismiss()
                    }) {
                        Text(primaryButtonTitle)
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                    }
                } else {
                    // 無料枠終了・サブスク期限切れの場合はサブスク購入画面を表示
                    Button(action: {
                        showSubscriptionView = true
                    }) {
                        Text(primaryButtonTitle)
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                    }

                    Button(action: {
                        dismiss()
                    }) {
                        Text("閉じる")
                            .font(.headline)
                            .foregroundColor(.blue)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                    }
                }
            }
            .padding(.horizontal, 32)
            .padding(.bottom, 40)
        }
        .sheet(isPresented: $showSubscriptionView, onDismiss: {
            // SubscriptionPurchaseView が閉じられたら、サブスクが有効になっているか確認
            if SubscriptionManager.shared.subscriptionStatus == .active {
                subscriptionCompleted = true
                // 親のシートも閉じる
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.3) {
                    dismiss()
                }
            }
        }) {
            SubscriptionPurchaseView()
        }
    }

    // MARK: - Computed Properties

    private var iconName: String {
        switch errorType {
        case .freeTrialEnded:
            return "gift.fill"
        case .monthlyLimitReached:
            return "clock.fill"
        case .subscriptionExpired:
            return "exclamationmark.triangle.fill"
        }
    }

    private var iconColor: Color {
        switch errorType {
        case .freeTrialEnded:
            return .orange
        case .monthlyLimitReached:
            return .blue
        case .subscriptionExpired:
            return .red
        }
    }

    private var title: String {
        switch errorType {
        case .freeTrialEnded:
            return "無料お試し期間が終了しました"
        case .monthlyLimitReached:
            return "今月の利用上限に達しました"
        case .subscriptionExpired:
            return "サブスクリプションが期限切れです"
        }
    }

    private var message: String {
        switch errorType {
        case .freeTrialEnded:
            return "無料お試しの20回分をすべて使い切りました。\n引き続きご利用いただくには、サブスクリプションにご登録ください。"
        case .monthlyLimitReached(let resetDate):
            return "今月の利用上限（100回）に達しました。\n\(resetDate)にリセットされます。"
        case .subscriptionExpired:
            return "サブスクリプションの有効期限が切れています。\n引き続きご利用いただくには、サブスクリプションを更新してください。"
        }
    }

    private var primaryButtonTitle: String {
        switch errorType {
        case .freeTrialEnded:
            return "サブスクリプションを始める"
        case .monthlyLimitReached:
            return "OK"
        case .subscriptionExpired:
            return "サブスクリプションを更新"
        }
    }
}

#Preview {
    FreeTrialEndedView(errorType: .freeTrialEnded)
}

#Preview("Monthly Limit") {
    FreeTrialEndedView(errorType: .monthlyLimitReached(resetDate: "2025-12-01"))
}

#Preview("Subscription Expired") {
    FreeTrialEndedView(errorType: .subscriptionExpired)
}
