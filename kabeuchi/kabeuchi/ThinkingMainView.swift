//
//  ThinkingMainView.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import SwiftUI
import SwiftData
import AVFoundation
import Speech

#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

struct ThinkingMainView: View {
    // MARK: - Constants
    private let initialCoachMessage = OpenAIConfig.initialCoachMessage

    @State private var messages: [ChatMessage] = []
    @State private var currentRecordingText = ""
    @State private var isLoading = false
    @State private var conversationSummary = "会話の要約がここに表示されます"
    @State private var showToast = false
    @State private var isProcessingStop = false
    @State private var hasValidPermissions = false
    @State private var currentSessionHistory: ThinkingHistory?  // 現在のセッション履歴
    @State private var isTextInputMode = false  // テキスト入力モード
    @State private var textInput = ""  // テキスト入力内容
    @State private var pressStartTime: Date?  // ボタン押下開始時刻
    @State private var longPressTimer: Timer?  // 長押し検知用タイマー
    @State private var hasTriggeredLongPress = false  // 長押しが発火したか
    @State private var showUsageLimitSheet = false  // 利用上限警告シート表示フラグ
    @State private var usageLimitError: UsageLimitError?  // 利用上限エラー
    @State private var showWarning80Sheet = false  // 80回警告シート表示フラグ
    @State private var showWarning95Sheet = false  // 95回警告シート表示フラグ
    @State private var showMonthlyLimitSheet = false  // 月次上限到達シート表示フラグ
    @State private var monthlyLimitResetDate: String?  // 月次上限リセット日
    @State private var showSubscriptionExpiredSheet = false  // サブスク期限切れシート表示フラグ
    @FocusState private var isTextFieldFocused: Bool  // テキストフィールドのフォーカス状態
    @StateObject private var openAIService = OpenAIService()
    @StateObject private var audioRecorderService = AudioRecorderService()
    @StateObject private var speechRecognitionService = SpeechRecognitionService()
    @Environment(\.modelContext) private var modelContext
    @EnvironmentObject var sessionManager: SessionManager

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Chat Messages
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(spacing: 8) {
                            ForEach(messages) { message in
                                ChatMessageView(message: message)
                            }

                            // 録音中のメッセージ（リアルタイム音声認識結果を表示）
                            if audioRecorderService.isRecording || isProcessingStop {
                                HStack {
                                    Spacer()
                                    VStack(alignment: .trailing, spacing: 4) {
                                        VStack(alignment: .trailing, spacing: 8) {
                                            if !speechRecognitionService.currentTranscription.isEmpty {
                                                Text(speechRecognitionService.currentTranscription)
                                                    .font(.body)
                                                    .padding(12)
                                                    .background(Color.blue.opacity(0.1))
                                                    .foregroundColor(.blue)
                                                    .cornerRadius(16)
                                                    .overlay(
                                                        RoundedRectangle(cornerRadius: 16)
                                                            .stroke(Color.blue, lineWidth: 1)
                                                    )
                                            }

                                            HStack {
                                                Text(isProcessingStop ? "処理中..." : "録音中...")
                                                    .font(.caption)
                                                    .foregroundColor(.blue)
                                                Circle()
                                                    .fill(isProcessingStop ? Color.orange : Color.red)
                                                    .frame(width: 8, height: 8)
                                                    .opacity(0.8)
                                            }
                                            .padding(.horizontal, 12)
                                            .padding(.vertical, 6)
                                            .background(Color.blue.opacity(0.05))
                                            .cornerRadius(12)
                                        }

                                        Text("今")
                                            .font(.caption2)
                                            .foregroundColor(.gray)
                                    }
                                    .padding(.trailing, 16)
                                }
                                .id("recording")
                            }

                            // 要約生成中のメッセージ
                            if isLoading {
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            ProgressView()
                                                .scaleEffect(0.8)
                                            Text("")
                                                .font(.body)
                                        }
                                        .padding(12)
                                        .background(Color.gray.opacity(0.1))
                                        .foregroundColor(.gray)
                                        .cornerRadius(16)

                                        Text("今")
                                            .font(.caption2)
                                            .foregroundColor(.gray)
                                    }
                                    .padding(.leading, 16)
                                    Spacer()
                                }
                                .id("loading")
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.top, 8)
                        .padding(.bottom, 16)
                    }
                    .background(Color(.systemGray6))
                    .onChange(of: messages.count) { _, _ in
                        if let lastMessage = messages.last {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo(lastMessage.id, anchor: .bottom)
                            }
                        }
                    }
                    .onChange(of: audioRecorderService.isRecording) { _, isRecording in
                        if isRecording {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo("recording", anchor: .bottom)
                            }
                        }
                    }
                    .onChange(of: speechRecognitionService.currentTranscription) { _, _ in
                        if audioRecorderService.isRecording || isProcessingStop {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo("recording", anchor: .bottom)
                            }
                        }
                    }
                    .onChange(of: isLoading) { _, loading in
                        if loading {
                            withAnimation(.easeInOut(duration: 0.3)) {
                                proxy.scrollTo("loading", anchor: .bottom)
                            }
                        }
                    }
                }

            // Input Area
            VStack {
                Divider()

                // テキスト入力フィールド（テキストモード時のみ表示）
                if isTextInputMode {
                    HStack(alignment: .bottom, spacing: 12) {
                        TextEditor(text: $textInput)
                            .frame(minHeight: 40, maxHeight: 80)
                            .padding(8)
                            .background(Color(.systemGray6))
                            .cornerRadius(8)
                            .focused($isTextFieldFocused)
                            .scrollContentBackground(.hidden)

                        Button(action: sendTextMessage) {
                            Image(systemName: "arrow.up.circle.fill")
                                .font(.system(size: 32))
                                .foregroundColor(textInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? .gray : .blue)
                        }
                        .disabled(textInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
                }

                HStack(spacing: 16) {
                    // 要約フィールド
                    VStack(alignment: .leading, spacing: 8) {
                        ScrollView {
                            Text(conversationSummary)
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                        }
                        .frame(height: isTextInputMode ? 80 : 120)
                        .padding(12)
                        .background(Color.gray.opacity(0.1))
                        .cornerRadius(8)
                    }
                    .frame(maxWidth: .infinity)

                    // ボタンエリア
                    VStack(spacing: 8) {
                        // 録音/テキストボタン
                        ZStack {
                            Circle()
                                .fill(isTextInputMode ? Color.green : (audioRecorderService.isRecording ? Color.red : Color.blue))
                                .frame(width: 60, height: 60)

                            if isTextInputMode {
                                Image(systemName: "keyboard")
                                    .font(.system(size: 20))
                                    .foregroundColor(.white)
                            } else if audioRecorderService.isRecording {
                                Rectangle()
                                    .fill(Color.white)
                                    .frame(width: 16, height: 16)
                                    .cornerRadius(3)
                            } else {
                                Image(systemName: "mic.fill")
                                    .font(.system(size: 20))
                                    .foregroundColor(.white)
                            }
                        }
                        .animation(.easeInOut(duration: 0.2), value: audioRecorderService.isRecording)
                        .animation(.easeInOut(duration: 0.2), value: isTextInputMode)
                        .frame(width: 60, height: 60)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in
                                    // ボタンを押した瞬間にタイマーを開始
                                    if longPressTimer == nil {
                                        print("👆 ボタン押下開始")
                                        hasTriggeredLongPress = false

                                        // 0.5秒後に長押しとして検知
                                        longPressTimer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: false) { _ in
                                            print("✅ 長押し検出 - モード切替")
                                            hasTriggeredLongPress = true
                                            toggleInputMode()
                                        }
                                    }
                                }
                                .onEnded { _ in
                                    // タイマーをキャンセル
                                    longPressTimer?.invalidate()
                                    longPressTimer = nil

                                    print("👆 ボタン押下終了")

                                    // 長押しが発火していない場合のみタップアクション実行
                                    if !hasTriggeredLongPress {
                                        print("✅ タップ検出 - アクション実行")
                                        if isTextInputMode {
                                            // テキスト入力モード時はアクションなし
                                        } else {
                                            // 音声入力モード
                                            if audioRecorderService.isRecording {
                                                stopRecording()
                                            } else {
                                                startRecording()
                                            }
                                        }
                                    }
                                }
                        )

                        // モード表示
                        Text(isTextInputMode ? "テキスト入力モード" : "音声入力モード")
                            .font(.caption2)
                            .foregroundColor(.gray)
                            .frame(height: 12)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
            }
            .background(Color.white)
        }
        .background(Color(.systemGray6))
        .preferredColorScheme(.light)
        .sheet(isPresented: $showUsageLimitSheet) {
            if let error = usageLimitError {
                FreeTrialEndedView(errorType: error)
            }
        }
        .sheet(isPresented: $showWarning80Sheet) {
            UsageWarningView(warningType: .warning80) {
                let userProfileRepository = UserProfileRepository(modelContext: modelContext)
                try? userProfileRepository.markWarning80Shown()
                print("✅ 80回警告を記録しました")
            }
        }
        .sheet(isPresented: $showWarning95Sheet) {
            UsageWarningView(warningType: .warning95) {
                let userProfileRepository = UserProfileRepository(modelContext: modelContext)
                try? userProfileRepository.markWarning95Shown()
                print("✅ 95回警告を記録しました")
            }
        }
        .sheet(isPresented: $showMonthlyLimitSheet) {
            if let resetDate = monthlyLimitResetDate {
                MonthlyLimitReachedView(resetDate: resetDate)
            }
        }
        .sheet(isPresented: $showSubscriptionExpiredSheet) {
            SubscriptionExpiredView()
        }
        .onAppear {
            print("🚀 ThinkingMainView.onAppear が呼ばれました")

            // NavigationBarの外観設定
            let appearance = UINavigationBarAppearance()
            appearance.configureWithOpaqueBackground()
            appearance.backgroundColor = UIColor.systemGray6.withAlphaComponent(0.85)
            UINavigationBar.appearance().standardAppearance = appearance
            UINavigationBar.appearance().scrollEdgeAppearance = appearance

            // 履歴再開の処理
            if sessionManager.shouldResumeSession, let history = sessionManager.resumeHistory {
                print("📖 履歴から会話を再開します")
                restoreConversation(from: history)
                sessionManager.clearResumeState()
            } else if messages.isEmpty {
                // 初回起動時にコーチからの初期メッセージを表示
                print("✅ 初期メッセージを表示します (messages.count: \(messages.count))")
                addAIResponse(initialCoachMessage)
            } else {
                print("⏭️ メッセージが既に存在するためスキップ (messages.count: \(messages.count))")
            }

            checkPermissionsOnStartup()
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.willEnterForegroundNotification)) { _ in
            checkPermissionsOnStartup()
        }
        .overlay(
            // トーストメッセージ
            VStack {
                Spacer()

                if showToast {
                    HStack {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(.white)
                            .font(.system(size: 16))

                        Text("要約と会話履歴をコピー")
                            .font(.system(size: 14, weight: .medium))
                            .foregroundColor(.white)
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                    .background(
                        RoundedRectangle(cornerRadius: 25)
                            .fill(Color.black.opacity(0.8))
                    )
                    .transition(.asymmetric(
                        insertion: .move(edge: .bottom).combined(with: .opacity),
                        removal: .opacity
                    ))
                    .animation(.spring(response: 0.5, dampingFraction: 0.8), value: showToast)
                }

                Spacer().frame(height: 100)
            }
            .animation(.spring(response: 0.5, dampingFraction: 0.8), value: showToast)
        )
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: copyToClipboard) {
                    Image(systemName: "doc.on.clipboard")
                        .font(.system(size: 18))
                        .foregroundColor(.gray.opacity(0.6))
                }
            }

            ToolbarItem(placement: .principal) {
                VStack(spacing: 2) {
                    Text("Kabeuchi")
                        .font(.headline)
                        .fontWeight(.bold)
                        .foregroundColor(.blue)
                    Text("あなたの思考を整理する")
                        .font(.caption2)
                        .foregroundColor(.gray)
                }
            }

            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: startNewSession) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 20))
                        .foregroundColor(.blue)
                }
            }
        }
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // 音声録音開始（高速化版）
    private func startRecording() {
        print("🎤 録音開始要求")

        if hasValidPermissions {
            print("🚀 権限OK - 高速開始")

            // 即座にUI更新
            withAnimation {
                // UI状態を即座に更新（実際の処理完了前）
            }

            // 並列で高速開始
            Task {
                async let recordingResult = startRecordingFast()
                async let listeningResult = startListeningFast()

                let (recordSuccess, listenSuccess) = await (recordingResult, listeningResult)

                await MainActor.run {
                    if !recordSuccess || !listenSuccess {
                        // 失敗時のみUI戻す
                        if !recordSuccess {
                            self.addSystemMessage("録音の開始に失敗しました。")
                        }
                        if !listenSuccess {
                            self.addSystemMessage("音声認識の開始に失敗しました。")
                        }
                    } else {
                        print("✅ 高速録音・音声認識開始成功")
                    }
                }
            }
        } else {
            print("❌ 権限なし - 権限リクエスト開始")
            requestPermissionsAndStart()
        }
    }

    // 高速録音開始
    private func startRecordingFast() async -> Bool {
        return audioRecorderService.fastStartRecording()
    }

    // 高速リスニング開始
    private func startListeningFast() async -> Bool {
        do {
            try speechRecognitionService.fastStartListening()
            return true
        } catch {
            print("❌ 高速音声認識開始失敗: \(error)")
            return false
        }
    }

    // 権限リクエストと開始
    private func requestPermissionsAndStart() {
        Task {
            let hasMicPermission = await audioRecorderService.requestPermission()
            let hasSpeechPermission = await speechRecognitionService.requestPermission()
            print("🔐 マイクパーミッション: \(hasMicPermission)")
            print("🔐 音声認識パーミッション: \(hasSpeechPermission)")

            await MainActor.run {
                if hasMicPermission && hasSpeechPermission {
                    self.hasValidPermissions = true
                    self.prepareServices()

                    let recordSuccess = self.audioRecorderService.startRecording()
                    if recordSuccess {
                        do {
                            try self.speechRecognitionService.startListening()
                            print("🎵 権限取得後の録音・音声認識開始成功")
                        } catch {
                            print("❌ 権限取得後の音声認識開始失敗: \(error)")
                            self.addSystemMessage("音声認識の開始に失敗しました。")
                        }
                    } else {
                        self.addSystemMessage("録音の開始に失敗しました。")
                    }
                } else {
                    if !hasMicPermission {
                        self.addSystemMessage("マイクの使用が許可されていません。設定から許可してください。")
                    }
                    if !hasSpeechPermission {
                        self.addSystemMessage("音声認識の使用が許可されていません。設定から許可してください。")
                    }
                }
            }
        }
    }

    // 音声録音停止と要約生成
    private func stopRecording() {
        print("⏹️ 録音停止要求")

        // 処理中フラグをONにする
        isProcessingStop = true

        guard let audioURL = audioRecorderService.stopRecording() else {
            print("❌ 録音停止失敗")
            addSystemMessage("録音の停止に失敗しました。")
            isProcessingStop = false
            return
        }

        print("✅ 録音停止成功: \(audioURL.path)")

        // 1秒待ってから音声認識を停止（音声入力が追いつくまで待つ）
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
            print("⏰ 1秒経過、音声認識処理を完了")

            // リアルタイム音声認識を停止
            self.speechRecognitionService.stopListening()
            print("🛑 リアルタイム音声認識停止")

            // リアルタイム認識の結果があれば、それを使用
            let finalText = self.speechRecognitionService.currentTranscription

            if !finalText.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty {
                print("✅ リアルタイム音声認識結果を使用: \(finalText)")
                // 処理中フラグをOFFにする
                self.isProcessingStop = false
                // 認識されたテキストをユーザーメッセージとして追加
                self.addUserMessage(finalText)
                // 短文応答生成
                self.generateResponse(from: finalText)
            } else {
                // フォールバック: ファイルベースの音声認識
                print("🔄 ファイルベース音声認識にフォールバック")

                // ファイル存在確認
                if FileManager.default.fileExists(atPath: audioURL.path) {
                    let fileSize = (try? FileManager.default.attributesOfItem(atPath: audioURL.path)[FileAttributeKey.size] as? Int64) ?? 0
                    print("📁 ファイルサイズ: \(fileSize) bytes")

                    // 音声認識を実行
                    Task {
                        do {
                            print("🎵 ファイルベース音声認識開始")
                            let transcribedText = try await self.speechRecognitionService.transcribeAudio(from: audioURL)
                            print("✅ ファイルベース音声認識成功: \(transcribedText)")

                            await MainActor.run {
                                // 処理中フラグをOFFにする
                                self.isProcessingStop = false
                                // 認識されたテキストをユーザーメッセージとして追加
                                self.addUserMessage(transcribedText)

                                // 短文応答生成
                                self.generateResponse(from: transcribedText)
                            }
                        } catch {
                            print("❌ ファイルベース音声認識失敗: \(error)")
                            await MainActor.run {
                                // 処理中フラグをOFFにする
                                self.isProcessingStop = false
                                self.addSystemMessage("音声認識に失敗しました: \(error.localizedDescription)")
                            }
                        }
                    }
                } else {
                    print("❌ 録音ファイルが見つかりません")
                    // 処理中フラグをOFFにする
                    self.isProcessingStop = false
                    self.addSystemMessage("録音ファイルが見つかりません。")
                }
            }
        }
    }

    // メッセージ追加関数
    private func addUserMessage(_ content: String) {
        let message = ChatMessage(
            content: content,
            type: .userVoice,
            timestamp: Date()
        )
        messages.append(message)

        // SwiftDataセッションを保存/更新
        saveOrUpdateSession()
    }

    private func addAIResponse(_ content: String) {
        let message = ChatMessage(
            content: content,
            type: .aiResponse,
            timestamp: Date()
        )
        messages.append(message)
        print("📝 AIレスポンスを追加しました。メッセージ数: \(messages.count)")
        print("📝 追加した内容: \(content)")

        // SwiftDataセッションを更新
        saveOrUpdateSession()
    }

    private func addAIMessage(_ content: String) {
        let message = ChatMessage(
            content: content,
            type: .aiSummary,
            timestamp: Date()
        )
        messages.append(message)
    }

    private func addSystemMessage(_ content: String) {
        let message = ChatMessage(
            content: content,
            type: .system,
            timestamp: Date()
        )
        messages.append(message)
    }

    // 短文応答生成
    private func generateResponse(from text: String) {
        guard !text.trimmingCharacters(in: CharacterSet.whitespacesAndNewlines).isEmpty else {
            return
        }

        isLoading = true

        Task {
            do {
                // セッションIDを取得（ThinkingHistoryのUUIDを使用）
                let sessionId = currentSessionHistory?.id.uuidString ?? UUID().uuidString

                // 会話履歴を構築
                let conversationHistory = buildConversationHistory()
                let (reply, usageInfo) = try await openAIService.generateResponse(text, conversationHistory: conversationHistory, sessionId: sessionId)
                await MainActor.run {
                    self.addAIResponse(reply)
                    self.isLoading = false
                    self.updateConversationSummary()

                    // 段階的警告チェック（サブスク会員のみ）
                    if usageInfo.limitType == "monthly" {
                        self.checkUsageWarnings(usageInfo: usageInfo)
                    }
                }
            } catch {
                print("❌ Error generating response: \(error)")
                await MainActor.run {
                    self.isLoading = false

                    // UsageLimitErrorの場合は詳細に分岐
                    if let usageLimitError = error as? UsageLimitError {
                        print("⚠️ 利用上限エラーを検出: \(usageLimitError)")

                        switch usageLimitError {
                        case .freeTrialEnded:
                            self.usageLimitError = usageLimitError
                            self.showUsageLimitSheet = true

                        case .monthlyLimitReached(let resetDate):
                            self.monthlyLimitResetDate = resetDate
                            self.showMonthlyLimitSheet = true

                        case .subscriptionExpired:
                            self.showSubscriptionExpiredSheet = true
                        }
                    } else {
                        // その他のエラーはメッセージとして表示
                        self.addAIResponse("応答の生成に失敗しました。もう一度お試しください。\nエラー: \(error.localizedDescription)")
                    }
                }
            }
        }
    }

    // 会話履歴を構築
    private func buildConversationHistory() -> String {
        let recentMessages = messages.suffix(OpenAIConfig.conversationHistoryLimit)
        let nickname = getNickname()
        return recentMessages.map { message in
            switch message.type {
            case .userVoice:
                return "\(nickname): \(message.content)"
            case .aiResponse:
                return "コーチ: \(message.content)"
            default:
                return ""
            }
        }.filter { !$0.isEmpty }.joined(separator: "\n")
    }

    // 会話全体の要約を更新
    private func updateConversationSummary() {
        guard !messages.isEmpty else {
            conversationSummary = "会話の要約がここに表示されます"
            return
        }

        let nickname = getNickname()
        let relevantMessages = messages.filter { $0.type == .userVoice || $0.type == .aiResponse }
        let messageTexts = relevantMessages.map { message in
            switch message.type {
            case .userVoice:
                return "\(nickname): \(message.content)"
            case .aiResponse:
                return "コーチ: \(message.content)"
            default:
                return ""
            }
        }
        let conversationText = messageTexts.joined(separator: "\n\n")

        // 十分な会話が蓄積されたら長文要約を生成
        print("📊 要約生成チェック: relevantMessages.count = \(relevantMessages.count)")
        if relevantMessages.count >= 4 {
            print("✅ 要約生成条件を満たしました。要約生成を開始します...")
            Task {
                do {
                    // セッションIDを取得
                    let sessionId = currentSessionHistory?.id.uuidString ?? UUID().uuidString
                    print("🔑 セッションID: \(sessionId)")
                    print("📝 会話テキスト長: \(conversationText.count)文字")

                    let longSummary = try await openAIService.generateLongSummary(conversationText, sessionId: sessionId)

                    print("✅ 要約生成成功！要約長: \(longSummary.count)文字")
                    await MainActor.run {
                        self.conversationSummary = longSummary

                        // SwiftDataセッションを更新（要約付き）
                        saveOrUpdateSession()
                    }
                } catch {
                    print("❌ 要約生成エラー: \(error)")
                    print("❌ エラー詳細: \(error.localizedDescription)")
                    await MainActor.run {
                        self.conversationSummary = "要約の生成に失敗しました: \(error.localizedDescription)"
                    }
                }
            }
        } else {
            print("⏭️ 要約生成スキップ: メッセージ数が不足 (\(relevantMessages.count) < 4)")
            conversationSummary = "会話が蓄積されると、ここに詳細な思考整理の要約が表示されます"
        }
    }

    // クリップボードにコピー
    private func copyToClipboard() {
        let copyContent = buildCopyContent()

        #if canImport(UIKit)
        UIPasteboard.general.string = copyContent
        #elseif canImport(AppKit)
        NSPasteboard.general.setString(copyContent, forType: .string)
        #endif

        print("📋 クリップボードにコピーしました")

        // トーストメッセージを表示
        withAnimation {
            showToast = true
        }

        // 2秒後に自動で非表示
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            withAnimation {
                showToast = false
            }
        }
    }

    // コピー用コンテンツを構築
    private func buildCopyContent() -> String {
        var content = "=== 思考整理セッション ===\n\n"

        // 要約部分
        content += "【要約】\n"
        content += conversationSummary
        content += "\n\n"

        // 会話履歴部分
        content += "【会話履歴】\n"

        let nickname = getNickname()
        let chatHistory = messages.map { message in
            switch message.type {
            case .userVoice:
                return "\(nickname): \(message.content)"
            case .aiResponse:
                return "コーチ: \(message.content)"
            case .aiSummary:
                return "コーチ要約: \(message.content)"
            case .system:
                return "システム: \(message.content)"
            }
        }.joined(separator: "\n")

        content += chatHistory

        return content
    }

    // ニックネームを取得
    private func getNickname() -> String {
        let descriptor = FetchDescriptor<UserProfile>(
            sortBy: [SortDescriptor(\.createdAt, order: .forward)]
        )

        do {
            let profiles = try modelContext.fetch(descriptor)
            if let profile = profiles.first, !profile.nickname.isEmpty {
                return profile.nickname
            }
        } catch {
            print("ニックネームの読み込みに失敗: \(error)")
        }

        return "ユーザー"
    }

    // 起動時・フォアグラウンド復帰時の権限確認
    private func checkPermissionsOnStartup() {
        print("🔐 権限状態確認開始")

        let micStatus = AVAudioApplication.shared.recordPermission
        let speechStatus = SFSpeechRecognizer.authorizationStatus()

        let newPermissionState = (micStatus == .granted && speechStatus == .authorized)

        print("🔐 マイク権限: \(micStatus.rawValue), 音声認識権限: \(speechStatus.rawValue)")
        print("🔐 権限状態: \(newPermissionState)")

        if newPermissionState != hasValidPermissions {
            hasValidPermissions = newPermissionState

            if hasValidPermissions {
                print("✅ 権限OK - 事前初期化開始")
                prepareServices()
            } else {
                print("❌ 権限不足")
            }
        }
    }

    // サービスの事前初期化
    private func prepareServices() {
        audioRecorderService.prepareForRecording()
        speechRecognitionService.prepareForListening()
        print("🚀 事前初期化完了")
    }

    // SwiftDataに履歴を保存または更新
    private func saveOrUpdateSession() {
        let repository = ThinkingHistoryRepository(modelContext: modelContext)

        // 会話内容を生成
        let nickname = getNickname()
        let relevantMessages = messages.filter { $0.type == .userVoice || $0.type == .aiResponse }

        // 初期メッセージのみの場合は保存しない
        if relevantMessages.count == 1 && relevantMessages.first?.content == initialCoachMessage {
            print("⏭️ 初期メッセージのみのため履歴を保存しません")
            return
        }

        let messageTexts = relevantMessages.map { message in
            switch message.type {
            case .userVoice:
                return "\(nickname): \(message.content)"
            case .aiResponse:
                return "コーチ: \(message.content)"
            default:
                return ""
            }
        }
        let conversationText = messageTexts.joined(separator: "\n\n")

        // 要約テキスト（まだ生成されていない場合は空文字）
        let summaryText = conversationSummary == "会話の要約がここに表示されます" ||
                         conversationSummary == "会話が蓄積されると、ここに詳細な思考整理の要約が表示されます"
                         ? "" : conversationSummary

        do {
            if let existingHistory = currentSessionHistory {
                // 既存のセッションを更新
                try repository.updateHistory(existingHistory, conversation: conversationText, summary: summaryText)
            } else {
                // 新しいセッションを作成
                let newHistory = try repository.saveHistory(conversation: conversationText, summary: summaryText)
                currentSessionHistory = newHistory
            }
        } catch {
            print("❌ 履歴の保存/更新に失敗しました: \(error)")
        }
    }

    // 新規壁打ちセッションを開始
    private func startNewSession() {
        // 現在のメッセージがあれば最後に保存
        if !messages.isEmpty {
            saveOrUpdateSession()
        }

        // 画面をクリア
        messages = []
        conversationSummary = "会話の要約がここに表示されます"
        currentSessionHistory = nil
        currentRecordingText = ""
        isLoading = false

        // コーチからの初期メッセージを追加
        addAIResponse(initialCoachMessage)

        print("🆕 新規壁打ちセッションを開始しました")
    }

    // 履歴から会話を復元
    private func restoreConversation(from history: ThinkingHistory) {
        print("🔄 会話を復元しています...")

        // 会話内容をパース
        messages = parseConversationToMessages(history.conversation)

        // 要約を復元
        if !history.summary.isEmpty {
            conversationSummary = history.summary
        }

        // 現在のセッション履歴として設定
        currentSessionHistory = history

        print("✅ 会話を復元しました: \(messages.count)件のメッセージ")
    }

    // 会話テキストをChatMessageの配列に変換
    private func parseConversationToMessages(_ conversation: String) -> [ChatMessage] {
        var parsedMessages: [ChatMessage] = []

        // 改行で分割
        let lines = conversation.components(separatedBy: "\n\n")

        for line in lines {
            let trimmed = line.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmed.isEmpty { continue }

            // "ニックネーム: " または "コーチ: " で始まるかチェック
            if let colonIndex = trimmed.firstIndex(of: ":") {
                let speaker = String(trimmed[..<colonIndex])
                let content = String(trimmed[trimmed.index(after: colonIndex)...]).trimmingCharacters(in: .whitespaces)

                let messageType: ChatMessage.MessageType = speaker == "コーチ" ? .aiResponse : .userVoice

                let message = ChatMessage(
                    content: content,
                    type: messageType,
                    timestamp: Date()
                )
                parsedMessages.append(message)
            }
        }

        return parsedMessages
    }

    // 入力モード切替
    private func toggleInputMode() {
        // 録音中の場合は停止
        if audioRecorderService.isRecording {
            stopRecording()
        }

        // モード切替（アニメーションを短く）
        withAnimation(.easeInOut(duration: 0.2)) {
            isTextInputMode.toggle()
        }

        // テキスト入力モードに切り替えた場合、キーボードを即座に表示
        if isTextInputMode {
            // アニメーション完了を待たずにフォーカスを当てる
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                isTextFieldFocused = true
            }
        } else {
            isTextFieldFocused = false
        }

        // モード切替のフィードバック（触覚）
        #if canImport(UIKit)
        let generator = UIImpactFeedbackGenerator(style: .medium)
        generator.impactOccurred()
        #endif

        print("🔄 入力モード切替: \(isTextInputMode ? "テキスト" : "音声")")
    }

    // テキストメッセージ送信
    private func sendTextMessage() {
        let messageText = textInput.trimmingCharacters(in: .whitespacesAndNewlines)

        guard !messageText.isEmpty else {
            return
        }

        // ユーザーメッセージを追加（テキスト入力として区別）
        let message = ChatMessage(
            content: messageText,
            type: .userVoice,  // 既存のuserVoice型を使用
            timestamp: Date()
        )
        messages.append(message)

        // SwiftDataセッションを保存/更新
        saveOrUpdateSession()

        // テキストフィールドをクリア
        textInput = ""

        // AI応答を生成
        generateResponse(from: messageText)

        print("📝 テキストメッセージ送信: \(messageText)")
    }

    // 段階的警告チェック（80回・95回到達時）
    private func checkUsageWarnings(usageInfo: UsageInfo) {
        let userProfileRepository = UserProfileRepository(modelContext: modelContext)

        do {
            let profile = try userProfileRepository.getCurrentProfile()

            // 使用回数を計算（100 - 残り回数）
            let usageCount = 100 - usageInfo.remainingCount

            // 80回警告チェック
            if usageCount == 80 {
                let shouldShow80 = shouldShowWarning(lastShown: profile.lastWarning80ShownAt)
                if shouldShow80 {
                    print("⚠️ 80回警告を表示")
                    self.showWarning80Sheet = true
                }
            }

            // 95回警告チェック
            if usageCount == 95 {
                let shouldShow95 = shouldShowWarning(lastShown: profile.lastWarning95ShownAt)
                if shouldShow95 {
                    print("⚠️ 95回警告を表示")
                    self.showWarning95Sheet = true
                }
            }
        } catch {
            print("❌ UserProfile取得エラー: \(error)")
        }
    }

    // 警告表示判定（当日中に既に表示していたらfalse）
    private func shouldShowWarning(lastShown: Date?) -> Bool {
        guard let lastShown = lastShown else {
            return true
        }

        return !Calendar.current.isDateInToday(lastShown)
    }
}