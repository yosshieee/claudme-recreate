# 概要
- フレームワーク、アーキテクチャ図、構造を含む技術設計に関するものです。
- ここに開発したいネイティブアプリの技術要件を記載していきます。

# 現状の技術構成
## 対応端末
- iPhoneSE, 14,17
- iPad
- iPad mini

## iPhone/iPadアプリ選択技術構成
- Interface:SwiftUI
- Language:Swift
- Testing System:Swift Testing with XCTest UI Tests
- Storage:Swift Data
- Host in CloudKit:使用しない

## サーバ・インフラ環境
- Firebase Authentication：認証（Apple/Googleサインインなど）
- Cloud Run：API（メインAPIサーバー）
- Cloud Functions：要約処理（非同期処理）
- Firestore：データベース（リアルタイムDB）
- Cloud Storage：ストレージ（音声ファイル）
- Cloud Build：CI/CD（自動デプロイ）

## 想定する利用シーン
- 普段はiPhone/ipadで音声入力や簡単なテキストの入力修正削除を行います。


# 将来的な技術拡張性
- 現時点では、以下の技術構成を実装する必要はないですが、将来的な拡張を想定し、アプリケーションのクラス設計・コーディング、インフラ、もろもろの設定、データベース設計・構築、データの持ち方等、ソフトウェア/アプリ開発に関わる全般的な技術構成・要素について、考慮したうえでの実装を現段階から行ってください。

## 対応端末
- iPhoneSE, 14,17
- Androidスマホ
- iPad
- iPad mini
- Apple Watch
- Mac

## 今後の展望としての利用シーン
- 普段はiPhone/ipadで音声入力や簡単なテキストの入力修正削除を行います。たまに、Androidからこの操作を行うこともあると思います。
- 一方で1日一回は振り返りをするときには、Macでがっつりとキーボード入力音声入力や今日のまとめを行います。
- また音声入力をさくっと行うなどは、Apple Watchから行ったりすることも想定しています。
