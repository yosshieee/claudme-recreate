//
//  AccountSettingsView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/30.
//

import SwiftUI
import SwiftData
import FirebaseAuth

struct AccountSettingsView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var viewModel: AccountSettingsViewModel?
    @State private var showEmailAuthView = false
    @State private var isEmailLinked = false
    @State private var isEmailVerified = false
    @State private var linkedEmail: String?

    var body: some View {
        Group {
            if let viewModel = viewModel {
                List {
                    Section(header: Text("ユーザー情報")) {
                        HStack {
                            Text("ニックネーム")
                                .foregroundColor(.gray)
                            Spacer()
                            TextField("ニックネームを入力", text: Binding(
                                get: { viewModel.nickname },
                                set: { viewModel.nickname = $0 }
                            ))
                                .multilineTextAlignment(.trailing)
                                .foregroundColor(.black)
                        }
                        .padding(.vertical, 4)
                    }

                    Section {
                        if isEmailLinked {
                            // メールアドレスが登録済みの場合
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text("登録メールアドレス")
                                        .foregroundColor(.gray)
                                    Spacer()
                                    Text(linkedEmail ?? "")
                                        .foregroundColor(.black)
                                }

                                if isEmailVerified {
                                    HStack(spacing: 4) {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundColor(.green)
                                        Text("認証済み")
                                            .font(.caption)
                                            .foregroundColor(.green)
                                    }
                                } else {
                                    HStack(spacing: 4) {
                                        Image(systemName: "exclamationmark.circle.fill")
                                            .foregroundColor(.orange)
                                        Text("未認証（確認メールをチェックしてください）")
                                            .font(.caption)
                                            .foregroundColor(.orange)
                                    }
                                }
                            }
                            .padding(.vertical, 4)
                        } else {
                            // メールアドレスが未登録の場合
                            Button(action: {
                                showEmailAuthView = true
                            }) {
                                HStack {
                                    Image(systemName: "envelope.fill")
                                        .foregroundColor(.blue)
                                    Text("メールアドレスを登録")
                                        .foregroundColor(.blue)
                                    Spacer()
                                    Image(systemName: "chevron.right")
                                        .foregroundColor(.gray)
                                        .font(.caption)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                    } header: {
                        Text("メールアドレス認証")
                    } footer: {
                        Text("メールアドレスを登録すると、アカウントの復旧やデータの保護が可能になります。")
                    }

                    if let errorMessage = viewModel.errorMessage {
                        Section {
                            Text(errorMessage)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())
                .navigationTitle("アカウント設定")
                .navigationBarTitleDisplayMode(.inline)
                .disabled(viewModel.isLoading)
                .sheet(isPresented: $showEmailAuthView) {
                    EmailAuthView()
                }
                .onAppear {
                    checkEmailStatus()
                }
            } else {
                ProgressView()
            }
        }
        .onAppear {
            if viewModel == nil {
                // 正しいmodelContextでViewModelを初期化
                let repository = UserProfileRepository(modelContext: modelContext)
                let newViewModel = AccountSettingsViewModel(repository: repository)
                viewModel = newViewModel

                Task {
                    await newViewModel.loadProfile()
                }
            }
        }
    }

    // MARK: - Methods

    private func checkEmailStatus() {
        Task {
            do {
                // ユーザー情報を最新化
                try await FirebaseService.shared.reloadUser()

                // メールアドレスが登録されているかチェック
                if let user = Auth.auth().currentUser,
                   let email = user.email {
                    await MainActor.run {
                        self.isEmailLinked = true
                        self.linkedEmail = email
                        self.isEmailVerified = FirebaseService.shared.isEmailVerified()
                    }
                } else {
                    await MainActor.run {
                        self.isEmailLinked = false
                        self.linkedEmail = nil
                        self.isEmailVerified = false
                    }
                }
            } catch {
                print("❌ メールアドレス状態の確認に失敗: \(error)")
            }
        }
    }
}

#Preview {
    NavigationView {
        AccountSettingsView()
    }
}