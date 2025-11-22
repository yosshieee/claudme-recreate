//
//  UsageWarningView.swift
//  kabeuchi
//
//  段階的使用回数警告UI（80回・95回到達時）
//

import SwiftUI

struct UsageWarningView: View {
    @Environment(\.dismiss) var dismiss
    let warningType: WarningType
    let onDismiss: () -> Void

    enum WarningType {
        case warning80  // 80回到達（残り20回）
        case warning95  // 95回到達（残り5回）

        var remainingCount: Int {
            switch self {
            case .warning80: return 20
            case .warning95: return 5
            }
        }

        var title: String {
            "⚠️ 使用回数が上限に近づいています"
        }

        var message: String {
            switch self {
            case .warning80:
                return "今月の残りは20回です。来月1日（JST）にリセットされます。"
            case .warning95:
                return "今月の残りは5回です。計画的にご利用ください。"
            }
        }

        var iconColor: Color {
            switch self {
            case .warning80: return .orange
            case .warning95: return .red
            }
        }
    }

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 60))
                .foregroundColor(warningType.iconColor)

            Text(warningType.title)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)

            VStack(alignment: .leading, spacing: 12) {
                Text(warningType.message)
                    .font(.body)
                    .foregroundColor(.secondary)

                HStack {
                    Text("残り回数:")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(warningType.remainingCount)回")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundColor(warningType.iconColor)
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
            }

            Button {
                onDismiss()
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
}

#Preview {
    UsageWarningView(warningType: .warning80) {
        print("Dismissed")
    }
}

#Preview("Warning 95") {
    UsageWarningView(warningType: .warning95) {
        print("Dismissed")
    }
}
