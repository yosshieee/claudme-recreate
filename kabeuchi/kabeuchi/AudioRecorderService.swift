//
//  AudioRecorderService.swift
//  kabeuchi
//
//  Created by 永橋 剛 on 2025/09/27.
//

import Foundation
import AVFoundation

class AudioRecorderService: NSObject, ObservableObject {
    @Published var isRecording = false
    @Published var recordingLevel: Float = 0.0

    private var audioRecorder: AVAudioRecorder?
    private var audioSession: AVAudioSession = AVAudioSession.sharedInstance()
    private var isReadyToRecord = false

    override init() {
        super.init()
        setupAudioSession()
    }

    private func setupAudioSession() {
        do {
            try audioSession.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
            try audioSession.setActive(true)
        } catch {
            print("❌ オーディオセッションの設定に失敗: \(error)")
        }
    }

    func requestPermission() async -> Bool {
        await withCheckedContinuation { continuation in
            AVAudioApplication.requestRecordPermission { granted in
                continuation.resume(returning: granted)
            }
        }
    }

    // 事前初期化処理
    func prepareForRecording() {
        if !isReadyToRecord {
            setupAudioSession()
            isReadyToRecord = true
            print("🎵 AudioRecorder事前初期化完了")
        }
    }

    // 高速録音開始
    func fastStartRecording() -> Bool {
        if !isReadyToRecord {
            prepareForRecording()
        }
        return startRecording()
    }

    func startRecording() -> Bool {
        let documentsPath = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        let audioFilename = documentsPath.appendingPathComponent("recording_\(Date().timeIntervalSince1970).m4a")

        let settings = [
            AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
            AVSampleRateKey: 12000,
            AVNumberOfChannelsKey: 1,
            AVEncoderAudioQualityKey: AVAudioQuality.high.rawValue
        ]

        do {
            audioRecorder = try AVAudioRecorder(url: audioFilename, settings: settings)
            audioRecorder?.delegate = self
            audioRecorder?.isMeteringEnabled = true

            let success = audioRecorder?.record() ?? false
            if success {
                isRecording = true
                print("✅ 録音開始成功: \(audioFilename.path)")
            } else {
                print("❌ 録音開始失敗")
            }
            return success
        } catch {
            print("❌ 録音の初期化に失敗: \(error)")
            return false
        }
    }

    func stopRecording() -> URL? {
        guard let recorder = audioRecorder, recorder.isRecording else {
            print("❌ 録音されていません")
            return nil
        }

        recorder.stop()
        isRecording = false

        let url = recorder.url
        print("📁 録音ファイル: \(url.path)")
        return url
    }
}

extension AudioRecorderService: AVAudioRecorderDelegate {
    func audioRecorderDidFinishRecording(_ recorder: AVAudioRecorder, successfully flag: Bool) {
        isRecording = false
        if flag {
            print("✅ 録音正常終了")
        } else {
            print("❌ 録音異常終了")
        }
    }

    func audioRecorderEncodeErrorDidOccur(_ recorder: AVAudioRecorder, error: Error?) {
        isRecording = false
        if let error = error {
            print("❌ 録音エンコードエラー: \(error)")
        }
    }
}