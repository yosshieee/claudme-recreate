//
//  KabeuchiAPIClient.swift
//  kabeuchi
//
//  GCP Cloud Run バックエンドAPIクライアント
//

import Foundation

class KabeuchiAPIClient {
    static let shared = KabeuchiAPIClient()

    // Cloud Run URL（環境によって自動切り替え）
    #if DEBUG
    private let baseURL = "https://kabeuchi-backend-dev-184570759091.asia-northeast1.run.app"
    #else
    private let baseURL = "https://kabeuchi-api-y6n3ji5voa-an.a.run.app"
    #endif

    private init() {}

    /// AIコーチの短文応答を取得
    func getCoachComment(text: String, sessionId: String, conversationHistory: String? = nil) async throws -> CoachCommentResponse {
        let endpoint = "\(baseURL)/coach/comment"

        // Firebase IDトークンを取得
        let idToken = try await FirebaseService.shared.getIDToken()

        // リクエストボディ
        let requestBody = CoachCommentRequest(
            text: text,
            sessionId: sessionId,
            conversationHistory: conversationHistory
        )

        // URLRequest作成
        guard let url = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(idToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        // リクエスト送信
        let (data, response) = try await URLSession.shared.data(for: request)

        // レスポンスチェック
        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            // 403エラーの詳細を判定
            if httpResponse.statusCode == 403 {
                if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                    switch errorResponse.error {
                    case "FREE_TRIAL_ENDED":
                        throw UsageLimitError.freeTrialEnded
                    case "MONTHLY_LIMIT_REACHED":
                        let resetDate = errorResponse.resetDate ?? ""
                        throw UsageLimitError.monthlyLimitReached(resetDate: resetDate)
                    case "SUBSCRIPTION_EXPIRED":
                        throw UsageLimitError.subscriptionExpired
                    default:
                        throw APIError.serverError(errorResponse.message)
                    }
                }
            }

            // その他のエラー
            if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw APIError.serverError(errorResponse.message)
            }
            throw APIError.httpError(httpResponse.statusCode)
        }

        // 成功レスポンスをデコード
        let responseData = try JSONDecoder().decode(CoachCommentResponse.self, from: data)
        return responseData
    }

    /// 長文要約を取得
    func getSummary(conversationText: String, sessionId: String) async throws -> SummaryResponse {
        let endpoint = "\(baseURL)/coach/summary"

        let idToken = try await FirebaseService.shared.getIDToken()

        let requestBody = SummaryRequest(
            conversationText: conversationText,
            sessionId: sessionId
        )

        guard let url = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(idToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.invalidResponse
        }

        let responseData = try JSONDecoder().decode(SummaryResponse.self, from: data)
        return responseData
    }

    /// ユーザープロファイル（ニックネーム）を保存
    func saveProfile(nickname: String) async throws {
        let endpoint = "\(baseURL)/profile"

        let idToken = try await FirebaseService.shared.getIDToken()

        let requestBody = ProfileSaveRequest(nickname: nickname)

        guard let url = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(idToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONEncoder().encode(requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw APIError.serverError(errorResponse.message)
            }
            throw APIError.httpError(httpResponse.statusCode)
        }
    }

    /// ユーザープロファイル（ニックネーム）を取得
    func getProfile() async throws -> ProfileResponse {
        let endpoint = "\(baseURL)/profile"

        let idToken = try await FirebaseService.shared.getIDToken()

        guard let url = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(idToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.invalidResponse
        }

        let responseData = try JSONDecoder().decode(ProfileResponse.self, from: data)
        return responseData
    }

    /// ユーザー状態を取得
    func getUserState() async throws -> UserStateResponse {
        let endpoint = "\(baseURL)/user/state"

        let idToken = try await FirebaseService.shared.getIDToken()

        guard let url = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue("Bearer \(idToken)", forHTTPHeaderField: "Authorization")

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.invalidResponse
        }

        let responseData = try JSONDecoder().decode(UserStateResponse.self, from: data)
        return responseData
    }

    /// サーバー設定を取得
    func getConfig() async throws -> AppConfigResponse {
        let endpoint = "\(baseURL)/config"

        guard let url = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "GET"

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse,
              (200...299).contains(httpResponse.statusCode) else {
            throw APIError.invalidResponse
        }

        let responseData = try JSONDecoder().decode(AppConfigResponse.self, from: data)
        return responseData
    }

    /// サブスクリプション状態を更新
    func updateSubscriptionStatus(
        status: String,
        expiresAt: String?,
        originalTransactionId: String?
    ) async throws {
        let endpoint = "\(baseURL)/subscription/update"

        let idToken = try await FirebaseService.shared.getIDToken()

        var requestBody: [String: Any] = [
            "subscriptionStatus": status
        ]

        if let expiresAt = expiresAt {
            requestBody["expiresAt"] = expiresAt
        }

        if let originalTransactionId = originalTransactionId {
            requestBody["originalTransactionId"] = originalTransactionId
        }

        guard let url = URL(string: endpoint) else {
            throw APIError.invalidURL
        }

        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(idToken)", forHTTPHeaderField: "Authorization")
        request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)

        let (data, response) = try await URLSession.shared.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw APIError.invalidResponse
        }

        guard (200...299).contains(httpResponse.statusCode) else {
            if let errorResponse = try? JSONDecoder().decode(ErrorResponse.self, from: data) {
                throw APIError.serverError(errorResponse.message)
            }
            throw APIError.httpError(httpResponse.statusCode)
        }
    }
}

// MARK: - Request Models

struct CoachCommentRequest: Codable {
    let text: String
    let sessionId: String
    let conversationHistory: String?
}

struct SummaryRequest: Codable {
    let conversationText: String
    let sessionId: String
}

struct ProfileSaveRequest: Codable {
    let nickname: String
}

// MARK: - Response Models

struct CoachCommentResponse: Codable {
    let reply: String
    let timestamp: String
    let usageInfo: UsageInfo
}

struct SummaryResponse: Codable {
    let summary: String
    let timestamp: String
}

struct ProfileResponse: Codable {
    let nickname: String?
    let createdAt: String?
    let updatedAt: String?
}

struct UserStateResponse: Codable {
    let freeTrialRemaining: Int
    let freeTrialUsed: Int
    let subscriptionStatus: String
    let hasEverSubscribed: Bool
    let subscriptionExpiresAt: String?
    let monthlyUsageCount: Int
    let monthlyLimit: Int
    let currentMonth: String
    let planVersion: String
}

struct AppConfigResponse: Codable {
    let freeTrialCount: Int
    let monthlyLimit: Int
    let subscriptionPrice: Int
    let subscriptionProductId: String
    let planVersion: String
}

struct UsageInfo: Codable {
    let remainingCount: Int
    let limitType: String  // "monthly" or "freeTrial"
    let resetDate: String?
}

struct ErrorResponse: Codable {
    let error: String
    let message: String
    let resetDate: String?
}

// MARK: - Errors

enum UsageLimitError: Error, LocalizedError {
    case freeTrialEnded
    case monthlyLimitReached(resetDate: String)
    case subscriptionExpired

    var errorDescription: String? {
        switch self {
        case .freeTrialEnded:
            return "無料枠（20回）を使い切りました"
        case .monthlyLimitReached(let resetDate):
            return "今月の上限（100回）に達しました。リセット日: \(resetDate)"
        case .subscriptionExpired:
            return "サブスクが期限切れです"
        }
    }
}

enum APIError: Error, LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(Int)
    case serverError(String)
    case decodingError

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "無効なURLです"
        case .invalidResponse:
            return "サーバーからの応答が無効です"
        case .httpError(let code):
            return "HTTPエラー: \(code)"
        case .serverError(let message):
            return "サーバーエラー: \(message)"
        case .decodingError:
            return "データの解析に失敗しました"
        }
    }
}