//
//  ThinkingDetailView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI
import SwiftData

// 表示用メッセージモデル
struct DisplayMessage: Identifiable {
    let id = UUID()
    let content: String
    let isUser: Bool
    let speaker: String
}

struct ThinkingDetailView: View {
    let history: ThinkingHistory
    @State private var showCopyToast = false
    @EnvironmentObject var sessionManager: SessionManager
    @Environment(\.dismiss) private var dismiss

    // 会話をパースしてメッセージリストに変換
    private var messages: [DisplayMessage] {
        parseConversation(history.conversation)
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                // 日時
                HStack {
                    Image(systemName: "calendar")
                        .foregroundColor(.secondary)
                    Text(history.formattedDate)
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }

                // 要約セクション
                if !history.summary.isEmpty {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            Text("要約")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Spacer()
                            Button(action: {
                                copyToClipboard(text: history.summary)
                            }) {
                                Image(systemName: "doc.on.doc")
                                    .font(.system(size: 16))
                                    .foregroundColor(.blue)
                            }
                        }

                        Text(history.summary)
                            .font(.body)
                            .foregroundColor(.primary)
                            .padding()
                            .background(Color.gray.opacity(0.1))
                            .cornerRadius(12)
                    }

                    Divider()
                }

                // 会話内容セクション（スレッド表示）
                VStack(alignment: .leading, spacing: 8) {
                    HStack {
                        Text("会話内容")
                            .font(.headline)
                            .foregroundColor(.primary)
                        Spacer()
                        Button(action: {
                            copyToClipboard(text: history.conversation)
                        }) {
                            Image(systemName: "doc.on.doc")
                                .font(.system(size: 16))
                                .foregroundColor(.blue)
                        }
                    }

                    // メッセージリスト
                    VStack(spacing: 12) {
                        ForEach(messages) { message in
                            MessageBubbleView(message: message)
                        }
                    }
                }

                // 再開ボタン
                Button(action: resumeConversation) {
                    HStack {
                        Image(systemName: "arrow.clockwise")
                            .font(.system(size: 18))
                        Text("この会話を再開する")
                            .font(.headline)
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .cornerRadius(12)
                }
                .padding(.top, 8)
            }
            .padding()
        }
        .navigationTitle("履歴詳細")
        .navigationBarTitleDisplayMode(.inline)
        .overlay(
            Group {
                if showCopyToast {
                    VStack {
                        Spacer()
                        Text("📋 コピーしました")
                            .font(.subheadline)
                            .foregroundColor(.white)
                            .padding()
                            .background(Color.black.opacity(0.7))
                            .cornerRadius(10)
                            .padding(.bottom, 50)
                    }
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                    .animation(.easeInOut, value: showCopyToast)
                }
            }
        )
    }

    // 会話テキストをパースしてメッセージリストに変換
    private func parseConversation(_ conversation: String) -> [DisplayMessage] {
        var messages: [DisplayMessage] = []

        // 改行で分割
        let lines = conversation.components(separatedBy: "\n\n")

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }

            // "ニックネーム: " または "コーチ: " で始まるかチェック
            if let colonIndex = trimmed.firstIndex(of: ":") {
                let speaker = String(trimmed[..<colonIndex])
                let content = String(trimmed[trimmed.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)

                let isUser = speaker != "コーチ"
                messages.append(DisplayMessage(content: content, isUser: isUser, speaker: speaker))
            }
        }

        return messages
    }

    private func copyToClipboard(text: String) {
        #if canImport(UIKit)
        UIPasteboard.general.string = text
        #elseif canImport(AppKit)
        NSPasteboard.general.setString(text, forType: .string)
        #endif

        withAnimation {
            showCopyToast = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            withAnimation {
                showCopyToast = false
            }
        }
    }

    // 会話を再開
    private func resumeConversation() {
        sessionManager.resumeConversation(from: history)
        dismiss()
    }
}

// メッセージ吹き出しビュー
struct MessageBubbleView: View {
    let message: DisplayMessage

    var body: some View {
        HStack {
            if message.isUser {
                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(message.content)
                        .font(.body)
                        .padding(12)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(16)
                        .textSelection(.enabled)

                    Text(message.speaker)
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                .padding(.trailing, 16)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(message.content)
                        .font(.body)
                        .padding(12)
                        .background(Color.green.opacity(0.1))
                        .foregroundColor(.black)
                        .cornerRadius(16)
                        .textSelection(.enabled)

                    Text(message.speaker)
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
                .padding(.leading, 16)

                Spacer()
            }
        }
    }
}
