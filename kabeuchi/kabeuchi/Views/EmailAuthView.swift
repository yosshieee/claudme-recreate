//
//  EmailAuthView.swift
//  kabeuchi
//
//  メールアドレス認証画面
//

import SwiftUI

struct EmailAuthView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showSuccessAlert = false
    @State private var isEmailVerified = false
    @State private var showVerificationAlert = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // ヘッダー
                    VStack(spacing: 12) {
                        Image(systemName: "envelope.circle.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)

                        Text("メールアドレス認証")
                            .font(.title2)
                            .fontWeight(.bold)

                        Text("アカウントをメールアドレスに紐付けて、\nデータを安全に保護しましょう")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)

                    // 入力フォーム
                    VStack(spacing: 16) {
                        // メールアドレス
                        VStack(alignment: .leading, spacing: 8) {
                            Text("メールアドレス")
                                .font(.subheadline)
                                .fontWeight(.medium)

                            TextField("example@mail.com", text: $email)
                                .textContentType(.emailAddress)
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        }

                        // パスワード
                        VStack(alignment: .leading, spacing: 8) {
                            Text("パスワード（8文字以上）")
                                .font(.subheadline)
                                .fontWeight(.medium)

                            SecureField("パスワードを入力", text: $password)
                                .textContentType(.newPassword)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        }

                        // パスワード確認
                        VStack(alignment: .leading, spacing: 8) {
                            Text("パスワード確認")
                                .font(.subheadline)
                                .fontWeight(.medium)

                            SecureField("もう一度入力", text: $confirmPassword)
                                .textContentType(.newPassword)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(12)
                        }
                    }
                    .padding(.horizontal, 24)

                    // エラーメッセージ
                    if let errorMessage = errorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .foregroundColor(.red)
                            Text(errorMessage)
                                .font(.subheadline)
                                .foregroundColor(.red)
                        }
                        .padding()
                        .background(Color.red.opacity(0.1))
                        .cornerRadius(12)
                        .padding(.horizontal, 24)
                    }

                    // 登録ボタン
                    Button(action: linkEmailPassword) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else {
                            Text("メールアドレスを登録")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                    }
                    .background(isFormValid ? Color.blue : Color.gray)
                    .cornerRadius(12)
                    .disabled(!isFormValid || isLoading)
                    .padding(.horizontal, 24)

                    Spacer()
                }
            }
            .navigationTitle("アカウント設定")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("閉じる") {
                        dismiss()
                    }
                }
            }
            .alert("登録完了", isPresented: $showSuccessAlert) {
                Button("確認メールを確認") {
                    dismiss()
                }
            } message: {
                Text("確認メールを送信しました。\nメールのリンクをクリックして認証を完了してください。")
            }
            .alert("メール認証が必要です", isPresented: $showVerificationAlert) {
                Button("OK") {}
            } message: {
                Text("メールアドレスの確認が完了していません。\n送信された確認メールのリンクをクリックしてください。")
            }
        }
    }

    // MARK: - Computed Properties

    private var isFormValid: Bool {
        !email.isEmpty &&
        !password.isEmpty &&
        password.count >= 8 &&
        password == confirmPassword &&
        isValidEmail(email)
    }

    // MARK: - Methods

    private func isValidEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }

    private func linkEmailPassword() {
        errorMessage = nil
        isLoading = true

        Task {
            do {
                try await FirebaseService.shared.linkEmailPassword(email: email, password: password)
                await MainActor.run {
                    isLoading = false
                    showSuccessAlert = true
                }
            } catch {
                await MainActor.run {
                    isLoading = false
                    errorMessage = error.localizedDescription
                }
            }
        }
    }
}

#Preview {
    EmailAuthView()
}
