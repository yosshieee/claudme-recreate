//
//  OpenAIConfig.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import Foundation

struct OpenAIConfig {
    // MARK: - API設定
    static var apiKey: String {
#if DEBUG
        if let envKey = ProcessInfo.processInfo.environment["OPENAI_API_KEY"], !envKey.isEmpty {
            return envKey
        }
#endif

        if let plistKey = Bundle.main.object(forInfoDictionaryKey: "OPENAI_API_KEY") as? String, !plistKey.isEmpty {
            return plistKey
        }

        assertionFailure("OPENAI_API_KEY is not configured. Set it via environment variable or Info.plist.")
        return ""
    }

    static let baseURL = "https://api.openai.com/v1/chat/completions"

    // MARK: - モデル設定
    struct ModelConfig {
        let model: String
        let maxTokens: Int
        let temperature: Double
    }

    // 短文応答用のモデル設定
    static let shortResponseModel = ModelConfig(
        model: "gpt-3.5-turbo",
        maxTokens: 100,
        temperature: 0.7
    )

    // 長文要約用のモデル設定
    static let summaryModel = ModelConfig(
        model: "gpt-3.5-turbo",
        maxTokens: 1500,
        temperature: 0.3
    )

    // MARK: - 会話履歴設定

    /// 会話履歴として考慮するメッセージ数（約20回のやり取り）
    static let conversationHistoryLimit = 40

    // MARK: - UI設定

    /// コーチからの初期メッセージ
    static let initialCoachMessage = """
お仕事の相談に乗ります！
もやもや・悩んでいることについて教えてください！！😊
"""

    // MARK: - システムプロンプト

    /// コーチング用のシステムプロンプト
    static func coachingSystemPrompt(conversationHistory: String) -> String {
        return """
あなたは優秀なビジネスに関する相談を受けるコーチングのプロです。壁打ちの相手として、ユーザーの考えを深めるための短い質問やコメントをしてください。

ルール：
- 基本的にはコーチングを行い、できる限りティーチングは行わない。
- 30文字以下で応答する
- 1つの質問を基本的には行う。ただし、コメントの内容がまとまっていないようであれば、コメントをし理解の確認や整理をしてあげる。
- こうしろというアドバイスではなく、質問をすることにより思考を促進する内容にする。
- 具体例や詳細を求める質問が効果的
- 以下に記載している「これまでの会話」を踏まえて応答する


これまでの会話：
\(conversationHistory)
"""
    }

    /// 要約用のシステムプロンプト
    static let summarySystemPrompt = """
これまでの壁打ち対話を分析し、思考プロセスの全体像をまとめてください。

以下の形式で長文の要約を作成してください：

# 🗒️ 20文字程度の簡潔な要約

# 🎯 主要な論点・気づき
## 論点1: [タイトル]
- 内容の詳細
- 関連する根拠や背景

## 論点2: [タイトル]
- 内容の詳細
- 関連する根拠や背景

# 🔍 論理的分析
- **思考の流れ**: どのように思考が発展したか
- **論理構造**: 議論のMECE性、因果関係の妥当性
- **前提条件**: 暗黙の前提や仮定の妥当性
- **根拠の強度**: 提示された根拠の信頼性（強/中/弱）

# ⚡ 重要な気づき・洞察
- このセッションで得られた最も重要な洞察
- 思考の転換点や新しい視点

# 🚧 今後の課題・検討事項
1. さらに深掘りが必要な点
2. 検証すべき仮説
3. 収集すべき情報・データ

# 📋 次のアクション
1. 具体的に取り組むべき事項
2. 意思決定に必要な選択肢の整理
3. タイムラインの検討

# 💡 推奨フレームワーク・参考書籍
- この問題に適用できる思考フレームワーク
- おすすめの書籍（タイトル、著者、推奨理由）
"""
}
