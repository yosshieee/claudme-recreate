//
//  MenuView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI

struct MenuView: View {
    @State private var stateManager = UserStateManager.shared
    @State private var configManager = AppConfigManager.shared
    @State private var showSignUpView = false
    @State private var showSignInView = false

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // ユーザー状態表示カード
                if stateManager.isLoading || stateManager.userState == nil {
                    ProgressView()
                        .padding()
                } else if let state = stateManager.userState {
                    UserStateCardView(userState: state)
                        .padding()
                }

                List {
                    // アカウント関連メニュー
                    Section {
                        // 無料枠を使い切った匿名ユーザーの場合: サインアップ/ログインを表示
                        if let state = stateManager.userState,
                           state.freeTrialRemaining <= 0 &&
                           !state.hasEverSubscribed &&
                           state.subscriptionStatus == "none" {
                            Button(action: {
                                showSignUpView = true
                            }) {
                                MenuItemView(icon: "person.badge.plus", title: "アカウント登録")
                            }
                            .buttonStyle(PlainButtonStyle())

                            Button(action: {
                                showSignInView = true
                            }) {
                                MenuItemView(icon: "person.fill.checkmark", title: "ログイン")
                            }
                            .buttonStyle(PlainButtonStyle())
                        }

                        NavigationLink(destination: AccountSettingsView()) {
                            MenuItemView(icon: "person.circle", title: "アカウント設定")
                        }
                        .buttonStyle(PlainButtonStyle())
                    }

                    // その他のメニュー
                    Section {
                        MenuItemView(icon: "doc.text", title: "利用規約")
                        MenuItemView(icon: "shield", title: "プライバシーポリシー")
                    }
                }
                .listStyle(PlainListStyle())

                Spacer()

                Text("アプリバージョン 1.0.0")
                    .font(.caption)
                    .foregroundColor(.gray)
                    .padding(.bottom, 100)
            }
            .navigationTitle("メニュー")
            .navigationBarTitleDisplayMode(.inline)
            .task {
                // サーバー設定を取得（初回のみ）
                try? await configManager.fetchConfig()

                // キャッシュがあれば即座に表示、なければAPI呼び出し
                await stateManager.fetchIfNeeded()
            }
            .sheet(isPresented: $showSignUpView) {
                SignUpView()
            }
            .sheet(isPresented: $showSignInView) {
                SignInView()
            }
        }
    }
}

struct MenuItemView: View {
    let icon: String
    let title: String

    var body: some View {
        HStack {
            Image(systemName: icon)
                .foregroundColor(.gray)
                .frame(width: 24)

            Text(title)
                .foregroundColor(.black)

            Spacer()
        }
        .padding(.vertical, 12)
    }
}

// MARK: - User State Card View

struct UserStateCardView: View {
    let userState: UserStateResponse
    @State private var showSubscriptionView = false
    @State private var showManageSubscriptionView = false

    // サブスクリプション表示モード
    enum SubscriptionDisplayMode {
        case premium        // プレミアム会員
        case freeTrial      // 無料お試し中
        case limitReached   // 上限到達
    }

    // 現在の表示モードを判定
    private var currentDisplayMode: SubscriptionDisplayMode {
        // 1. サブスクがアクティブならプレミアム会員
        if SubscriptionManager.shared.subscriptionStatus == .active {
            return .premium
        }

        // 2. 無料枠が残っていれば無料お試し中
        if userState.freeTrialRemaining > 0 {
            return .freeTrial
        }

        // 3. それ以外は上限到達
        return .limitReached
    }

    // 月間残り回数（プレミアム会員用）
    private var monthlyRemaining: Int {
        max(0, userState.monthlyLimit - userState.monthlyUsageCount)
    }

    // 月間使用回数（プレミアム会員用）
    private var monthlyUsed: Int {
        userState.monthlyUsageCount
    }

    // サブスク有効期限テキスト
    private var subscriptionExpirationText: String {
        guard let expirationDate = SubscriptionManager.shared.expirationDate else {
            return ""
        }

        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ja_JP")
        formatter.dateFormat = "yyyy年MM月dd日"
        return "有効期限: \(formatter.string(from: expirationDate))"
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            switch currentDisplayMode {
            case .premium:
                PremiumMemberView(
                    remaining: monthlyRemaining,
                    used: monthlyUsed,
                    expirationText: subscriptionExpirationText,
                    onManageTapped: {
                        showManageSubscriptionView = true
                    }
                )

            case .freeTrial:
                FreeTrialView(state: userState)

            case .limitReached:
                LimitReachedView(onSubscribeTapped: {
                    showSubscriptionView = true
                })
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
        .sheet(isPresented: $showSubscriptionView) {
            SubscriptionPurchaseView()
        }
        .sheet(isPresented: $showManageSubscriptionView) {
            ManageSubscriptionsView()
        }
    }
}

// MARK: - Premium Member View

struct PremiumMemberView: View {
    let remaining: Int
    let used: Int
    let expirationText: String
    let onManageTapped: () -> Void

    var warningLevel: WarningLevel {
        if remaining <= 0 {
            return .depleted
        } else if remaining <= 10 {
            return .critical
        } else if remaining <= 30 {
            return .warning
        } else {
            return .normal
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "star.fill")
                    .foregroundColor(.yellow)
                Text("プレミアム会員")
                    .font(.headline)
                    .foregroundColor(.primary)
            }

            HStack {
                Text("残り")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text("\(remaining)")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(warningLevel.color)

                Text("回")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()

                Text("使用: \(used)回")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Text("100回まで利用可能")
                .font(.caption)
                .foregroundColor(.secondary)

            if !expirationText.isEmpty {
                Text(expirationText)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }

            Button(action: onManageTapped) {
                Text("サブスク管理")
                    .font(.subheadline)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color(.systemGray5))
                    .cornerRadius(8)
            }
            .padding(.top, 4)
        }
    }
}

// MARK: - Free Trial View

struct FreeTrialView: View {
    let state: UserStateResponse

    var warningLevel: WarningLevel {
        if state.freeTrialRemaining <= 0 {
            return .depleted
        } else if state.freeTrialRemaining <= 5 {
            return .critical
        } else if state.freeTrialRemaining <= 10 {
            return .warning
        } else {
            return .normal
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "gift.fill")
                    .foregroundColor(.blue)
                Text("無料お試し")
                    .font(.headline)
                    .foregroundColor(.primary)
            }

            HStack {
                Text("残り")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text("\(state.freeTrialRemaining)")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(warningLevel.color)

                Text("回")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()
            }

            // 警告メッセージ
            if let warningMessage = warningLevel.message {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundColor(warningLevel.color)
                    Text(warningMessage)
                        .font(.caption)
                        .foregroundColor(warningLevel.color)
                }
                .padding(.top, 4)
            }
        }
    }
}

// MARK: - Limit Reached View

struct LimitReachedView: View {
    let onSubscribeTapped: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "gift.fill")
                    .foregroundColor(.blue)
                Text("無料お試し")
                    .font(.headline)
                    .foregroundColor(.primary)
            }

            HStack {
                Text("残り")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text("0")
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundColor(.red)

                Text("回")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()
            }

            // 警告メッセージ
            HStack(spacing: 4) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundColor(.red)
                Text("上限に達しました")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            .padding(.top, 4)

            Button(action: onSubscribeTapped) {
                Text("サブスクを始める")
                    .font(.subheadline)
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                    .background(Color.blue)
                    .cornerRadius(8)
            }
            .padding(.top, 4)
        }
    }
}

// MARK: - Subscriber View

struct SubscriberView: View {
    let state: UserStateResponse

    var usagePercentage: Double {
        guard state.monthlyLimit > 0 else { return 0 }
        let percentage = Double(state.monthlyUsageCount) / Double(state.monthlyLimit)
        // NaN チェック: 無効な値の場合は 0 を返す
        return percentage.isNaN || percentage.isInfinite ? 0 : percentage
    }

    var warningLevel: WarningLevel {
        if state.monthlyUsageCount >= state.monthlyLimit {
            return .depleted
        } else if usagePercentage >= 0.9 {
            return .critical
        } else if usagePercentage >= 0.7 {
            return .warning
        } else {
            return .normal
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "crown.fill")
                    .foregroundColor(.orange)
                Text("サブスクリプション")
                    .font(.headline)
                    .foregroundColor(.primary)
            }

            HStack {
                Text("今月の利用")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Text("\(state.monthlyUsageCount)")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(warningLevel.color)

                Text("/ \(state.monthlyLimit)回")
                    .font(.subheadline)
                    .foregroundColor(.secondary)

                Spacer()
            }

            // プログレスバー
            ProgressView(value: min(max(usagePercentage, 0), 1))
                .tint(warningLevel.color)

            // 警告メッセージ
            if let warningMessage = warningLevel.message {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .font(.caption)
                        .foregroundColor(warningLevel.color)
                    Text(warningMessage)
                        .font(.caption)
                        .foregroundColor(warningLevel.color)
                }
                .padding(.top, 4)
            }
        }
    }
}

// MARK: - Error Card View

struct ErrorCardView: View {
    let message: String

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: "exclamationmark.circle.fill")
                .foregroundColor(.red)
            Text(message)
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
}

// MARK: - Warning Level

enum WarningLevel {
    case normal
    case warning
    case critical
    case depleted

    var color: Color {
        switch self {
        case .normal:
            return .green
        case .warning:
            return .orange
        case .critical:
            return .red
        case .depleted:
            return .red
        }
    }

    var message: String? {
        switch self {
        case .normal:
            return nil
        case .warning:
            return "残りわずかです"
        case .critical:
            return "まもなく上限に達します"
        case .depleted:
            return "上限に達しました"
        }
    }
}