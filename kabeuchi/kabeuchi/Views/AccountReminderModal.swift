//
//  AccountReminderModal.swift
//  kabeuchi
//
//  アカウント登録リマインダーのモーダルUI
//

import SwiftUI

struct AccountReminderModal: View {
    @Environment(\.dismiss) var dismiss
    @State private var showEmailAuthView = false

    let onDismiss: () -> Void

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                Spacer()

                // アイコン
                Image(systemName: "shield.lefthalf.filled")
                    .font(.system(size: 60))
                    .foregroundColor(.blue)
                    .padding(.bottom, 24)

                // メッセージ
                VStack(spacing: 16) {
                    Text("🛡️ 思考の記録が増えてきました。")
                        .font(.title3)
                        .fontWeight(.semibold)
                        .multilineTextAlignment(.center)

                    Text("スマホの故障や紛失時、また別の端末でも続きが使えるように\nメール登録をおすすめしています。")
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)
                }
                .padding(.horizontal, 32)

                Spacer()

                // ボタン
                VStack(spacing: 12) {
                    // 「今すぐ登録する」ボタン
                    Button(action: {
                        showEmailAuthView = true
                    }) {
                        Text("今すぐ登録する")
                            .font(.headline)
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.blue)
                            .cornerRadius(12)
                    }

                    // 「後で」ボタン
                    Button(action: {
                        onDismiss()
                        dismiss()
                    }) {
                        Text("後で")
                            .font(.headline)
                            .foregroundColor(.primary)
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                    }
                }
                .padding(.horizontal, 32)
                .padding(.bottom, 40)
            }
            .navigationBarTitleDisplayMode(.inline)
            .sheet(isPresented: $showEmailAuthView) {
                EmailAuthView()
            }
        }
    }
}

#Preview {
    AccountReminderModal(onDismiss: {
        print("後でボタンがタップされました")
    })
}
