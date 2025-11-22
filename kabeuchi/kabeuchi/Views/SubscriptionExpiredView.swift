//
//  SubscriptionExpiredView.swift
//  kabeuchi
//
//  サブスク期限切れ時の警告UI
//

import SwiftUI

struct SubscriptionExpiredView: View {
    @Environment(\.dismiss) var dismiss
    @State private var showSubscriptionView = false

    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "clock.badge.exclamationmark.fill")
                .font(.system(size: 60))
                .foregroundColor(.orange)

            Text("サブスクが期限切れです")
                .font(.title2)
                .fontWeight(.bold)

            Text("サブスクが期限切れのため、新しいやりとりはできません。\n再加入して利用を再開できます。")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)

            Button {
                showSubscriptionView = true
            } label: {
                Text("再加入する")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
            }

            Button {
                dismiss()
            } label: {
                Text("あとで")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
        }
        .padding(32)
        .sheet(isPresented: $showSubscriptionView) {
            SubscriptionPurchaseView()
        }
    }
}

#Preview {
    SubscriptionExpiredView()
}
