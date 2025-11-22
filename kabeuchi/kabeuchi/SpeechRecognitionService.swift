//
//  SpeechRecognitionService.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/28.
//

import Foundation
import Speech
import AVFoundation

class SpeechRecognitionService: ObservableObject {
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "ja-JP"))
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private var isReadyToListen = false

    @Published var currentTranscription = ""
    @Published var isListening = false

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                switch status {
                case .authorized:
                    continuation.resume(returning: true)
                case .denied, .restricted, .notDetermined:
                    continuation.resume(returning: false)
                @unknown default:
                    continuation.resume(returning: false)
                }
            }
        }
    }

    // 事前初期化処理
    func prepareForListening() {
        if !isReadyToListen {
            do {
                // 権限確認
                guard AVAudioApplication.shared.recordPermission == .granted else {
                    print("❌ マイク権限なし")
                    return
                }

                let audioSession = AVAudioSession.sharedInstance()
                try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
                try audioSession.setActive(true)

                // 入力ノードが存在することを確認してからprepare
                let _ = audioEngine.inputNode
                audioEngine.prepare()

                isReadyToListen = true
                print("🎵 SpeechRecognition事前初期化完了")
            } catch {
                print("❌ SpeechRecognition事前初期化失敗: \(error)")
            }
        }
    }

    // 高速リスニング開始
    func fastStartListening() throws {
        if !isReadyToListen {
            prepareForListening()
        }
        try startListening()
    }

    func startListening() throws {
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            throw SpeechRecognitionError.recognizerUnavailable
        }

        if !isReadyToListen {
            // 権限確認
            guard AVAudioApplication.shared.recordPermission == .granted else {
                throw SpeechRecognitionError.permissionDenied
            }

            let audioSession = AVAudioSession.sharedInstance()
            try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
            try audioSession.setActive(true)

            // 入力ノードが存在することを確認してからprepare
            let _ = audioEngine.inputNode
            audioEngine.prepare()

            isReadyToListen = true
        }

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        let inputNode = audioEngine.inputNode

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true

        recognitionTask?.cancel()
        recognitionTask = nil

        recognitionTask = speechRecognizer.recognitionTask(with: request) { [weak self] result, error in
            DispatchQueue.main.async {
                if let result = result {
                    self?.currentTranscription = result.bestTranscription.formattedString
                }

                if error != nil || result?.isFinal == true {
                    self?.audioEngine.stop()
                    inputNode.removeTap(onBus: 0)
                    self?.recognitionTask = nil
                    self?.isListening = false
                }
            }
        }

        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            request.append(buffer)
        }

        if !audioEngine.isRunning {
            try audioEngine.start()
        }
        isListening = true
        currentTranscription = ""
    }

    func stopListening() {
        audioEngine.stop()
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
    }

    func transcribeAudio(from url: URL) async throws -> String {
        guard let speechRecognizer = speechRecognizer, speechRecognizer.isAvailable else {
            throw SpeechRecognitionError.recognizerUnavailable
        }

        let request = SFSpeechURLRecognitionRequest(url: url)
        request.shouldReportPartialResults = false

        return try await withCheckedThrowingContinuation { continuation in
            speechRecognizer.recognitionTask(with: request) { result, error in
                if let error = error {
                    continuation.resume(throwing: error)
                    return
                }

                guard let result = result else {
                    continuation.resume(throwing: SpeechRecognitionError.noResult)
                    return
                }

                if result.isFinal {
                    let transcription = result.bestTranscription.formattedString
                    continuation.resume(returning: transcription)
                }
            }
        }
    }
}

enum SpeechRecognitionError: Error, LocalizedError {
    case recognizerUnavailable
    case noResult
    case permissionDenied

    var errorDescription: String? {
        switch self {
        case .recognizerUnavailable:
            return "音声認識が利用できません"
        case .noResult:
            return "音声を認識できませんでした"
        case .permissionDenied:
            return "音声認識の許可が必要です"
        }
    }
}