# Firebase セットアップ手順（iOS）

## 1. GoogleService-Info.plist を取得

1. [Firebase Console](https://console.firebase.google.com/) にアクセス
2. `kabeuchi-backend` プロジェクトを選択
3. 歯車アイコン → **プロジェクトの設定**
4. **iOSアプリを追加** をクリック
   - **Apple バンドルID**: `com.yourcompany.kabeuchi`（仮）
   - アプリのニックネーム: `Kabeuchi`
   - App Store ID: （スキップ可）
5. **GoogleService-Info.plist** をダウンロード
6. ダウンロードしたファイルを Xcode プロジェクトのルート（`kabeuchi/` フォルダ）にドラッグ＆ドロップ
   - ✅ "Copy items if needed" にチェック
   - ✅ "Add to targets: kabeuchi" にチェック

## 2. Firebase SDK を Swift Package Manager で追加

### Xcode で実行：

1. Xcodeで `kabeuchi.xcodeproj` を開く
2. プロジェクトナビゲーターで **kabeuchi** プロジェクトを選択
3. **Package Dependencies** タブを選択
4. **+** ボタンをクリック
5. 以下のURLを入力：
   ```
   https://github.com/firebase/firebase-ios-sdk
   ```
6. **Dependency Rule**: "Up to Next Major Version" → `11.0.0`
7. **Add Package** をクリック
8. 以下のライブラリを選択：
   - ✅ **FirebaseAuth**
   - ✅ **FirebaseFirestore** （将来使用予定）
9. **Add Package** をクリック

## 3. 完了確認

プロジェクトに以下が追加されていることを確認：
- `GoogleService-Info.plist` がプロジェクトに含まれている
- Package Dependencies に `firebase-ios-sdk` が表示されている

次のステップ：コードの実装（`FirebaseService.swift` を作成）