//
//  ThinkingListView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI
import SwiftData

struct ThinkingListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ThinkingHistory.createdAt, order: .reverse) private var histories: [ThinkingHistory]

    var body: some View {
        NavigationView {
            VStack {
                if histories.isEmpty {
                    // データがない場合の表示
                    VStack(spacing: 16) {
                        Image(systemName: "tray")
                            .font(.system(size: 60))
                            .foregroundColor(.gray)
                        Text("まだ履歴がありません")
                            .font(.headline)
                            .foregroundColor(.gray)
                        Text("壁打ちタブで音声入力をすると\nここに履歴が保存されます")
                            .font(.caption)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    // 履歴リスト
                    List {
                        ForEach(histories) { history in
                            NavigationLink(destination: ThinkingDetailView(history: history)) {
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(history.title)
                                        .font(.headline)
                                        .foregroundColor(.black)
                                        .lineLimit(2)

                                    Text(history.formattedDate)
                                        .font(.caption)
                                        .foregroundColor(.gray)
                                }
                                .padding(.vertical, 8)
                            }
                        }
                        .onDelete(perform: deleteHistory)
                    }
                    .listStyle(PlainListStyle())
                }
            }
            .navigationTitle("一覧")
            .navigationBarTitleDisplayMode(.inline)
        }
    }

    private func deleteHistory(at offsets: IndexSet) {
        for index in offsets {
            let history = histories[index]
            modelContext.delete(history)
        }
        do {
            try modelContext.save()
        } catch {
            print("❌ 履歴の削除に失敗しました: \(error)")
        }
    }
}