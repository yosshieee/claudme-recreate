//
//  ChatMessageView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI
import SwiftData

struct ChatMessageView: View {
    let message: ChatMessage
    @Environment(\.modelContext) private var modelContext
    @State private var nickname: String = "ユーザー"

    private var timeFormatter: DateFormatter {
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        return formatter
    }

    var body: some View {
        HStack {
            if message.type == .userVoice {
                Spacer()

                VStack(alignment: .trailing, spacing: 4) {
                    Text(message.content)
                        .font(.body)
                        .padding(12)
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(16)
                        .textSelection(.enabled)

                    HStack(spacing: 4) {
                        Text(nickname)
                            .font(.caption2)
                            .foregroundColor(.gray)
                        Text(timeFormatter.string(from: message.timestamp))
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.trailing, 16)
            } else {
                VStack(alignment: .leading, spacing: 4) {
                    Text(message.content)
                        .font(.body)
                        .padding(12)
                        .background(
                            message.type == .aiResponse ? Color.green.opacity(0.1) :
                            message.type == .aiSummary ? Color.gray.opacity(0.1) :
                            Color.yellow.opacity(0.2)
                        )
                        .foregroundColor(.black)
                        .cornerRadius(16)
                        .textSelection(.enabled)

                    HStack(spacing: 4) {
                        Text("コーチ")
                            .font(.caption2)
                            .foregroundColor(.gray)
                        Text(timeFormatter.string(from: message.timestamp))
                            .font(.caption2)
                            .foregroundColor(.gray)
                    }
                }
                .padding(.leading, 16)

                Spacer()
            }
        }
        .onAppear {
            loadNickname()
        }
    }

    private func loadNickname() {
        let descriptor = FetchDescriptor<UserProfile>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        do {
            let profiles = try modelContext.fetch(descriptor)
            if let profile = profiles.first, !profile.nickname.isEmpty {
                nickname = profile.nickname
            }
        } catch {
            print("ニックネームの読み込みに失敗: \(error)")
        }
    }
}