//
//  FirebaseService.swift
//  kabeuchi
//
//  Firebase匿名認証とIDトークン管理
//

import Foundation
import FirebaseCore
import FirebaseAuth

class FirebaseService: ObservableObject {
    static let shared = FirebaseService()

    @Published var isSignedIn = false
    @Published var currentUserID: String?

    private init() {
        // Firebase初期化はkabeuchiApp.swiftで行う
        checkAuthState()
    }

    /// 認証状態を確認
    func checkAuthState() {
        if let user = Auth.auth().currentUser {
            self.isSignedIn = true
            self.currentUserID = user.uid
            print("[Firebase] Already signed in: \(user.uid)")
        } else {
            self.isSignedIn = false
            self.currentUserID = nil
        }
    }

    /// 匿名サインイン
    func signInAnonymously() async throws {
        do {
            let result = try await Auth.auth().signInAnonymously()

            await MainActor.run {
                self.isSignedIn = true
                self.currentUserID = result.user.uid
            }

            print("[Firebase] Anonymous sign-in successful: \(result.user.uid)")
        } catch {
            print("[Firebase] Sign-in error: \(error.localizedDescription)")
            throw error
        }
    }

    /// IDトークンを取得
    func getIDToken() async throws -> String {
        guard let user = Auth.auth().currentUser else {
            // ユーザーがサインインしていない場合、自動的に匿名サインイン
            try await signInAnonymously()
            guard let user = Auth.auth().currentUser else {
                throw FirebaseServiceError.notSignedIn
            }
            return try await user.getIDToken()
        }

        return try await user.getIDToken()
    }

    /// サインアウト
    func signOut() throws {
        try Auth.auth().signOut()
        self.isSignedIn = false
        self.currentUserID = nil
        print("[Firebase] Signed out")
    }

    /// メールアドレスで新規アカウント作成
    func signUpWithEmail(email: String, password: String) async throws -> String {
        do {
            let result = try await Auth.auth().createUser(withEmail: email, password: password)

            await MainActor.run {
                self.isSignedIn = true
                self.currentUserID = result.user.uid
            }

            print("[Firebase] Email sign-up successful: \(result.user.uid)")
            return result.user.uid
        } catch {
            print("[Firebase] Sign-up error: \(error.localizedDescription)")
            throw error
        }
    }

    /// メールアドレスでログイン
    func signInWithEmail(email: String, password: String) async throws -> String {
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)

            await MainActor.run {
                self.isSignedIn = true
                self.currentUserID = result.user.uid
            }

            print("[Firebase] Email sign-in successful: \(result.user.uid)")
            return result.user.uid
        } catch {
            print("[Firebase] Sign-in error: \(error.localizedDescription)")
            throw error
        }
    }

    /// パスワードリセットメールを送信
    func resetPassword(email: String) async throws {
        do {
            try await Auth.auth().sendPasswordReset(withEmail: email)
            print("[Firebase] Password reset email sent to: \(email)")
        } catch {
            print("[Firebase] Password reset error: \(error.localizedDescription)")
            throw error
        }
    }

    /// 匿名アカウントにメールアドレス・パスワードをリンク
    func linkEmailPassword(email: String, password: String) async throws {
        guard let user = Auth.auth().currentUser else {
            throw FirebaseServiceError.notSignedIn
        }

        // メールアドレス・パスワード認証情報を作成
        let credential = EmailAuthProvider.credential(withEmail: email, password: password)

        do {
            // 匿名アカウントにメール認証をリンク
            let result = try await user.link(with: credential)
            print("[Firebase] Email linked successfully: \(result.user.email ?? "")")

            // 確認メールを送信
            try await result.user.sendEmailVerification()
            print("[Firebase] Verification email sent to: \(email)")
        } catch let error as NSError {
            print("[Firebase] Link error: \(error.localizedDescription)")

            // エラーハンドリング
            if error.code == AuthErrorCode.emailAlreadyInUse.rawValue {
                throw FirebaseServiceError.emailAlreadyInUse
            } else if error.code == AuthErrorCode.invalidEmail.rawValue {
                throw FirebaseServiceError.invalidEmail
            } else if error.code == AuthErrorCode.weakPassword.rawValue {
                throw FirebaseServiceError.weakPassword
            } else {
                throw error
            }
        }
    }

    /// メールアドレス認証済みかチェック
    func isEmailVerified() -> Bool {
        return Auth.auth().currentUser?.isEmailVerified ?? false
    }

    /// メールアドレス確認メールを再送信
    func resendVerificationEmail() async throws {
        guard let user = Auth.auth().currentUser else {
            throw FirebaseServiceError.notSignedIn
        }

        try await user.sendEmailVerification()
        print("[Firebase] Verification email resent")
    }

    /// 現在のユーザー情報を更新（メール確認状態を最新化）
    func reloadUser() async throws {
        guard let user = Auth.auth().currentUser else {
            throw FirebaseServiceError.notSignedIn
        }

        try await user.reload()
        print("[Firebase] User reloaded, emailVerified: \(user.isEmailVerified)")
    }
}

enum FirebaseServiceError: Error, LocalizedError {
    case notSignedIn
    case tokenFetchFailed
    case emailAlreadyInUse
    case invalidEmail
    case weakPassword

    var errorDescription: String? {
        switch self {
        case .notSignedIn:
            return "ユーザーがサインインしていません"
        case .tokenFetchFailed:
            return "IDトークンの取得に失敗しました"
        case .emailAlreadyInUse:
            return "このメールアドレスは既に使用されています"
        case .invalidEmail:
            return "無効なメールアドレスです"
        case .weakPassword:
            return "パスワードが弱すぎます（8文字以上必要）"
        }
    }
}