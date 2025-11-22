//
//  SignUpView.swift
//  kabeuchi
//
//  サインアップ（新規アカウント作成）画面
//

import SwiftUI

struct SignUpView: View {
    @Environment(\.dismiss) private var dismiss
    @State private var email = ""
    @State private var password = ""
    @State private var confirmPassword = ""
    @State private var isLoading = false
    @State private var errorMessage: String?
    @State private var showSignInView = false

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 24) {
                    // ヘッダー
                    VStack(spacing: 8) {
                        Image(systemName: "person.badge.plus.fill")
                            .font(.system(size: 60))
                            .foregroundColor(.blue)
                            .padding(.top, 40)

                        Text("アカウント作成")
                            .font(.largeTitle)
                            .fontWeight(.bold)

                        Text("メールアドレスとパスワードで登録")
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
                            Text("パスワード（8文字以上）")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)

                            SecureField("パスワードを入力", text: $password)
                                .textContentType(.newPassword)
                                .padding()
                                .background(Color(.systemGray6))
                                .cornerRadius(10)
                        }

                        // パスワード確認入力
                        VStack(alignment: .leading, spacing: 8) {
                            Text("パスワード（確認）")
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundColor(.secondary)

                            SecureField("もう一度入力", text: $confirmPassword)
                                .textContentType(.newPassword)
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

                    // サインアップボタン
                    Button(action: {
                        Task {
                            await signUp()
                        }
                    }) {
                        if isLoading {
                            ProgressView()
                                .progressViewStyle(CircularProgressViewStyle(tint: .white))
                                .frame(maxWidth: .infinity)
                                .padding()
                        } else {
                            Text("アカウント作成")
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

                    // ログイン画面へのリンク
                    HStack(spacing: 4) {
                        Text("すでにアカウントをお持ちの方")
                            .font(.subheadline)
                            .foregroundColor(.secondary)

                        Button(action: {
                            showSignInView = true
                        }) {
                            Text("ログイン")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundColor(.blue)
                        }
                    }

                    Spacer()
                }
            }
            .navigationBarItems(trailing: Button("閉じる") {
                dismiss()
            })
            .sheet(isPresented: $showSignInView) {
                SignInView()
            }
        }
    }

    // MARK: - Validation

    private var isValid: Bool {
        !email.isEmpty &&
        password.count >= 8 &&
        password == confirmPassword &&
        email.contains("@")
    }

    // MARK: - Actions

    private func signUp() async {
        isLoading = true
        errorMessage = nil

        do {
            let uid = try await FirebaseService.shared.signUpWithEmail(email: email, password: password)
            print("✅ サインアップ成功: \(uid)")

            // 成功したら画面を閉じる
            await MainActor.run {
                dismiss()
            }
        } catch {
            print("❌ サインアップエラー: \(error.localizedDescription)")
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
        case 17007: // email-already-in-use
            return "このメールアドレスは既に登録されています"
        case 17008: // invalid-email
            return "メールアドレスの形式が正しくありません"
        case 17026: // weak-password
            return "パスワードが弱すぎます（8文字以上必要）"
        default:
            return error.localizedDescription
        }
    }
}

#Preview {
    SignUpView()
}
