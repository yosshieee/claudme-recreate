//
//  MonthlyLimitReachedView.swift
//  kabeuchi
//
//  月次上限（100回）到達時の警告UI
//

import SwiftUI

struct MonthlyLimitReachedView: View {
    @Environment(\.dismiss) var dismiss
    let resetDate: String

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)

            Text("⚠️ 今月の上限に達しました")
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 12) {
                Text("月100回のやりとり上限に達しました。")
                    .font(.body)
                    .foregroundColor(.secondary)

                if let formattedDate = formatResetDate(resetDate) {
                    HStack {
                        Text("リセット日:")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Spacer()
                        Text(formattedDate)
                            .font(.headline)
                            .foregroundColor(.orange)
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(10)
                }
            }

            Button {
                dismiss()
            } label: {
                Text("了解")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }
        }
        .padding(32)
    }

    /// ISO8601形式の日付を日本語表記に変換
    private func formatResetDate(_ isoDate: String) -> String? {
        let formatter = ISO8601DateFormatter()
        guard let date = formatter.date(from: isoDate) else {
            return nil
        }

        let dateFormatter = DateFormatter()
        dateFormatter.locale = Locale(identifier: "ja_JP")
        dateFormatter.dateStyle = .long
        dateFormatter.timeStyle = .none

        return dateFormatter.string(from: date)
    }
}

#Preview {
    MonthlyLimitReachedView(resetDate: "2025-12-01T00:00:00Z")
}
