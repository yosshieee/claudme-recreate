//
//  AccountSettingsViewModel.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/10/04.
//

import Foundation
import SwiftData

@MainActor
@Observable
class AccountSettingsViewModel {
    private var repository: UserProfileRepository

    var nickname: String = "" {
        didSet {
            // 自動保存をトリガー
            Task {
                await saveNickname()
            }
        }
    }

    var isLoading: Bool = false
    var errorMessage: String?

    init(repository: UserProfileRepository) {
        self.repository = repository
    }

    /// Repositoryを更新（Environment注入後に使用）
    func updateRepository(_ repository: UserProfileRepository) {
        self.repository = repository
    }

    /// プロファイルデータをロード
    func loadProfile() async {
        isLoading = true
        errorMessage = nil

        do {
            let profile = try repository.getCurrentProfile()
            nickname = profile.nickname
        } catch {
            errorMessage = "プロファイルの読み込みに失敗しました: \(error.localizedDescription)"
        }

        isLoading = false
    }

    /// ニックネームを保存
    private func saveNickname() async {
        do {
            try repository.updateNickname(nickname)
            errorMessage = nil
        } catch {
            errorMessage = "ニックネームの保存に失敗しました: \(error.localizedDescription)"
        }
    }

    /// 手動で同期を実行
    func syncWithFirestore() async {
        isLoading = true
        errorMessage = nil

        do {
            // Firestoreから最新データを取得してローカルを更新
            try await repository.syncFromFirestore()

            // ローカルの変更をFirestoreに送信
            let profile = try repository.getCurrentProfile()
            if profile.needsSync {
                try await repository.syncToFirestore(profile)
            }

            // UIを更新
            let updatedProfile = try repository.getCurrentProfile()
            nickname = updatedProfile.nickname
        } catch {
            errorMessage = "同期に失敗しました: \(error.localizedDescription)"
        }

        isLoading = false
    }
}
