//
//  SignInView.swift
//  kabeuchi
//
//  ログイン画面
//

import SwiftUI

struct SignInView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showPasswordResetView = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // ヘッダー
                    VStack(spacing: 8) {
                        Image(systemName: "person.fill.checkmark")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                            .padding(.top, 40)

                        Text("ログイン")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("メールアドレスとパスワードでログイン")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    .padding(.bottom, 20)

                    // 入力フォーム
                    VStack(spacing: 16) {
                        // メールアドレス入力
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

                        // パスワード入力
                        VStack(alignment: .leading, spacing: 8) {
                            Text("パスワード")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)

                            SecureField("パスワードを入力", text: $password)
                                .textContentType(.password)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal, 32)

                    // パスワードを忘れた場合
                    HStack {
                        Spacer()
                        Button(action: {
                            showPasswordResetView = true
                        }) {
                            Text("パスワードを忘れた場合")
                                .font(.caption)
                                .foregroundColor(.blue)
                        }
                    }
                    .padding(.horizontal, 32)
                    .padding(.top, -8)

                    // エラーメッセージ
                    if let errorMessage = errorMessage {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                    }

                    // ログインボタン
                    Button(action: {
                        Task {
                            await signIn()
                        }
                    }) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else {
                            Text("ログイン")
                                .font(.headline)
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding()
                        }
                    }
                    .background(isValid ? Color.blue : Color.gray)
                    .cornerRadius(12)
                    .padding(.horizontal, 32)
                    .disabled(!isValid || isLoading)

                    Spacer()
                }
            }
            .navigationBarItems(trailing: Button("閉じる") {
                dismiss()
            })
            .sheet(isPresented: $showPasswordResetView) {
                PasswordResetView()
            }
        }
    }

    // MARK: - Validation

    private var isValid: Bool {
        !email.isEmpty &&
        !password.isEmpty &&
        email.contains("@")
    }

    // MARK: - Actions

    private func signIn() async {
        isLoading = true
        errorMessage = nil

        do {
            let uid = try await FirebaseService.shared.signInWithEmail(email: email, password: password)
            print("✅ ログイン成功: \(uid)")

            // 成功したら画面を閉じる
            await MainActor.run {
                dismiss()
            }
        } catch {
            print("❌ ログインエラー: \(error.localizedDescription)")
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
        case 17009: // wrong-password
            return "パスワードが正しくありません"
        case 17011: // user-not-found
            return "このメールアドレスは登録されていません"
        case 17008: // invalid-email
            return "メールアドレスの形式が正しくありません"
        case 17010: // user-disabled
            return "このアカウントは無効化されています"
        default:
            return "ログインに失敗しました: \(error.localizedDescription)"
        }
    }
}

#Preview {
    SignInView()
}
