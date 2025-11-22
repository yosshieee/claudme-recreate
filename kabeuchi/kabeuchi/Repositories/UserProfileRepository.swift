//
//  UserProfileRepository.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/10/04.
//

import Foundation
import SwiftData

/// ユーザープロファイルのローカル保存とFirestore同期を管理するリポジトリ
/// 現在はローカル保存のみ実装、将来的にFirestore同期機能を追加予定
@MainActor
class UserProfileRepository: ObservableObject {
    private let modelContext: ModelContext

    init(modelContext: ModelContext) {
        self.modelContext = modelContext
    }

    // MARK: - ローカルデータ操作

    /// 現在のユーザープロファイルを取得（存在しない場合は新規作成）
    func getCurrentProfile() throws -> UserProfile {
        let descriptor = FetchDescriptor<UserProfile>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        let profiles = try modelContext.fetch(descriptor)

        if let existingProfile = profiles.first {
            return existingProfile
        } else {
            // 新規プロファイルを作成
            let newProfile = UserProfile()
            modelContext.insert(newProfile)
            try modelContext.save()
            return newProfile
        }
    }

    /// ニックネームを更新
    func updateNickname(_ nickname: String) throws {
        let profile = try getCurrentProfile()
        profile.updateNickname(nickname)
        try modelContext.save()

        // Firestore同期をトリガー
        Task {
            try? await syncToFirestore(profile)
        }
    }

    /// アカウント登録リマインダーを「後で」で閉じた日時を記録
    func dismissReminder() throws {
        let profile = try getCurrentProfile()
        profile.dismissReminder()
        try modelContext.save()
    }

    /// 80回警告を表示した日時を記録
    func markWarning80Shown() throws {
        let profile = try getCurrentProfile()
        profile.markWarning80Shown()
        try modelContext.save()
    }

    /// 95回警告を表示した日時を記録
    func markWarning95Shown() throws {
        let profile = try getCurrentProfile()
        profile.markWarning95Shown()
        try modelContext.save()
    }

    /// すべてのプロファイルを取得（デバッグ用）
    func fetchAllProfiles() throws -> [UserProfile] {
        let descriptor = FetchDescriptor<UserProfile>()
        return try modelContext.fetch(descriptor)
    }

    /// プロファイルを削除
    func deleteProfile(_ profile: UserProfile) throws {
        modelContext.delete(profile)
        try modelContext.save()
    }

    // MARK: - Firestore同期

    /// Firestoreからプロファイルをフェッチして同期
    func syncFromFirestore() async throws {
        let apiClient = KabeuchiAPIClient.shared

        // Firestoreからプロファイルを取得
        let response = try await apiClient.getProfile()

        // ニックネームが存在する場合のみローカルを更新
        if let nickname = response.nickname {
            let profile = try getCurrentProfile()

            // Firestoreのデータが新しい場合のみ更新
            if let firestoreUpdatedAt = response.updatedAt,
               let updatedDate = ISO8601DateFormatter().date(from: firestoreUpdatedAt),
               updatedDate > profile.updatedAt {
                profile.nickname = nickname
                profile.updatedAt = updatedDate
                profile.needsSync = false
                try modelContext.save()
            }
        }
    }

    /// ローカルの変更をFirestoreに同期
    func syncToFirestore(_ profile: UserProfile) async throws {
        let apiClient = KabeuchiAPIClient.shared

        // Firestoreに送信
        try await apiClient.saveProfile(nickname: profile.nickname)

        // 同期完了をマーク
        profile.needsSync = false
        profile.lastSyncedAt = Date()
        try modelContext.save()
    }

    /// 同期が必要なプロファイルを取得
    func getProfilesNeedingSync() throws -> [UserProfile] {
        let descriptor = FetchDescriptor<UserProfile>(
            predicate: #Predicate { $0.needsSync == true }
        )
        return try modelContext.fetch(descriptor)
    }
}
