//
//  PasswordResetView.swift
//  kabeuchi
//
//  パスワードリセット画面
//

import SwiftUI

struct PasswordResetView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showSuccessMessage = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // ヘッダー
                    VStack(spacing: 8) {
                        Image(systemName: "lock.rotation")
                            .font(.system(size: 60))
                            .foregroundColor(.orange)
                            .padding(.top, 40)

                        Text("パスワードリセット")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("登録したメールアドレスにリセットリンクを送信します")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }
                    .padding(.bottom, 20)

                    // 入力フォーム
                    VStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("メールアドレス")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)

                            TextField("example@email.com", text: $email)
                                .textContentType(.emailAddress)
                                .autocapitalization(.none)
                                .keyboardType(.emailAddress)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 32)

                    // エラーメッセージ
                    if let errorMessage = errorMessage {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    // 成功メッセージ
                    if showSuccessMessage {
                        VStack(spacing: 12) {
                            HStack {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundColor(.green)
                                Text("リセットメールを送信しました")
                                    .font(.subheadline)
                                    .foregroundColor(.green)
                            }
                            .padding()
                            .background(Color.green.opacity(0.1))
                            .cornerRadius(8)

                            Text("メールに記載されたリンクからパスワードをリセットしてください")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                        }
                        .padding(.horizontal, 32)
                    }

                    // 送信ボタン
                    Button(action: {
                        Task {
                            await resetPassword()
                        }
                    }) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else {
                            Text("リセットメールを送信")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                    }
                    .background(isValid ? Color.orange : Color.gray)
                    .cornerRadius(12)
                    .padding(.horizontal, 32)
                    .disabled(!isValid || isLoading || showSuccessMessage)

                    Spacer()
                }
            }
            .navigationBarItems(trailing: Button("閉じる") {
                dismiss()
            })
        }
    }

    // MARK: - Validation

    private var isValid: Bool {
        !email.isEmpty && email.contains("@")
    }

    // MARK: - Actions

    private func resetPassword() async {
        isLoading = true
        errorMessage = nil
        showSuccessMessage = false

        do {
            try await FirebaseService.shared.resetPassword(email: email)
            print("✅ パスワードリセットメール送信成功")

            await MainActor.run {
                showSuccessMessage = true
            }
        } catch {
            print("❌ パスワードリセットエラー: \(error.localizedDescription)")
            await MainActor.run {
                errorMessage = parseError(error)
            }
        }

        await MainActor.run {
            isLoading = false
        }
    }

    // MARK: - Error Handling

    private func parseError(_ error: Error) -> String {
        let nsError = error as NSError

        // Firebase Auth エラーコードを判定
        switch nsError.code {
        case 17011: // user-not-found
            return "このメールアドレスは登録されていません"
        case 17008: // invalid-email
            return "メールアドレスの形式が正しくありません"
        default:
            return "メール送信に失敗しました: \(error.localizedDescription)"
        }
    }
}

#Preview {
    PasswordResetView()
}
