//
//  RecordingStateManager.swift
//  kabeuchi
//
//  録音状態を管理するクラス
//  @Publishedプロパティでビュー更新を確実にする
//

import Foundation
import Combine

@MainActor
class RecordingStateManager: ObservableObject {
    // 累積された音声認識テキスト（バックグラウンドでの認識結果）
    @Published var accumulatedText: String = ""

    // リアルタイム音声認識テキスト（フォアグラウンドでの認識結果）
    @Published var realtimeText: String = ""

    // 表示用テキスト（累積 or リアルタイムのどちらかを自動選択）
    var displayText: String {
        // リアルタイムテキストがあればそれを優先、なければ累積テキスト
        return realtimeText.isEmpty ? accumulatedText : realtimeText
    }

    // バックグラウンド状態
    @Published var isInBackground: Bool = false

    // セグメント処理用
    @Published var lastSegmentHadSpeech: Bool = true
    @Published var silentSegmentCount: Int = 0

    // シングルトン
    static let shared = RecordingStateManager()

    private init() {}

    // テキストを追加（バックグラウンド処理用）
    func appendAccumulatedText(_ text: String) {
        if !text.isEmpty {
            if !accumulatedText.isEmpty {
                accumulatedText += " "
            }
            accumulatedText += text
            print("📝 累積テキスト更新: \(accumulatedText)")
        }
    }

    // リアルタイムテキストを更新（フォアグラウンド処理用）
    func updateRealtimeText(_ text: String) {
        realtimeText = text
    }

    // リセット
    func reset() {
        accumulatedText = ""
        realtimeText = ""
        lastSegmentHadSpeech = true
        silentSegmentCount = 0
    }
}
