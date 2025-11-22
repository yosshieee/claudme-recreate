# Kabeuchi Backend - Cloud Run API

壁打ちアプリのバックエンドAPI（Node.js + Express + Cloud Run）

## 概要

- **OpenAI API** 経由でAIコーチ応答・要約生成
- **Firebase Admin SDK** でIDトークン認証
- **Firestore** で会話履歴保存
- **Secret Manager** でAPIキー管理

---

## 初回セットアップ

### 1. GCPプロジェクト作成

```bash
gcloud projects create kabeuchi-backend
gcloud config set project kabeuchi-backend
gcloud config set run/region asia-northeast1
```

### 2. 必要なAPIを有効化

```bash
gcloud services enable run.googleapis.com
gcloud services enable cloudbuild.googleapis.com
gcloud services enable secretmanager.googleapis.com
gcloud services enable firestore.googleapis.com
gcloud services enable artifactregistry.googleapis.com
```

### 3. Firestore作成

GCP Console: https://console.cloud.google.com/firestore
- モード: Native
- リージョン: asia-northeast1

### 4. Firebase設定

Firebase Console: https://console.firebase.google.com
- プロジェクト追加（既存GCPプロジェクト選択）
- Authentication → Sign-in method → 匿名 を有効化

### 5. Secret Manager設定

```bash
# OpenAI APIキーを登録
echo -n "sk-..." | gcloud secrets create OPENAI_API_KEY --data-file=-
```

### 6. IAM権限設定

```bash
# Cloud Run Service Accountに権限付与
export PROJECT_NUMBER=$(gcloud projects describe kabeuchi-backend --format="value(projectNumber)")
export SA_EMAIL="${PROJECT_NUMBER}-compute@developer.gserviceaccount.com"

gcloud projects add-iam-policy-binding kabeuchi-backend \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/secretmanager.secretAccessor"

gcloud projects add-iam-policy-binding kabeuchi-backend \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/datastore.user"

gcloud projects add-iam-policy-binding kabeuchi-backend \
  --member="serviceAccount:${SA_EMAIL}" \
  --role="roles/artifactregistry.writer"
```

---

## デプロイ手順

### 開発環境へデプロイ

```bash
cd backend/
gcloud run deploy kabeuchi-backend-dev \
  --source . \
  --region asia-northeast1 \
  --allow-unauthenticated
```

### 本番環境へデプロイ

```bash
cd backend/
gcloud run deploy kabeuchi-backend \
  --source . \
  --region asia-northeast1 \
  --allow-unauthenticated
```

### デプロイ後の確認

```bash
# ヘルスチェック
curl https://kabeuchi-backend-dev-184570759091.asia-northeast1.run.app/health

# ログ確認
gcloud run services logs read kabeuchi-backend-dev --region asia-northeast1 --limit 20
```

---

## ローカル開発（Docker Compose）

### 前提条件

```bash
# GCP認証（Firestore/Secret Managerにアクセスするため）
gcloud auth application-default login
```

### 起動

```bash
npm run docker:build   # イメージビルド
npm run docker:up      # コンテナ起動
```

### テスト

```bash
curl http://localhost:8080/health
```

### 停止

```bash
npm run docker:down
```

---

## トラブルシューティング

### エラー: 401 Unauthorized

**原因:** Cloud Runの認証設定が未設定

**解決:**
1. GCP Console → Cloud Run → サービス選択
2. セキュリティタブ → 認証 → 「公開アクセスを許可する」

### エラー: Permission denied (Artifact Registry)

**原因:** Service Accountの権限不足

**解決:**
```bash
gcloud projects add-iam-policy-binding kabeuchi-backend \
  --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
  --role="roles/artifactregistry.writer"
```

### ESLintエラーでビルド失敗

**原因:** コードフォーマット違反

**解決:**
```bash
npm run lint     # エラー確認
npm run format   # 自動修正
```

---

## 環境設定

### GCPリソース

| 項目 | 値 |
|------|-----|
| **Project ID** | kabeuchi-backend |
| **Region** | asia-northeast1 |
| **開発環境** | kabeuchi-backend-dev |
| **本番環境** | kabeuchi-backend |

### URL

| 環境 | URL |
|------|-----|
| 開発 | https://kabeuchi-backend-dev-184570759091.asia-northeast1.run.app |
| 本番 | https://kabeuchi-api-y6n3ji5voa-an.a.run.app |

### Secret Manager

- `OPENAI_API_KEY` - OpenAI APIキー

### Firestore

- データベース: `(default)`
- モード: Native
- リージョン: asia-northeast1
- コレクション: `thinkingHistories`

---

## ローカル環境動作確認手順

Docker Composeによるローカル開発環境の動作確認手順：

### 1. コンテナ起動確認
```bash
npm run docker:build
npm run docker:up    # フォアグラウンド起動
# または
docker-compose up -d  # バックグラウンド起動
```

### 2. ヘルスチェック
```bash
curl http://localhost:8080/health
# 期待: {"ok":true,"timestamp":"...","service":"kabeuchi-api"}
```

### 3. ホットリロード確認
1. `src/server.js` を編集して保存
2. ログで `[nodemon] restarting due to changes...` を確認
3. 変更が即座に反映されることを確認

### 4. エラーハンドリング確認
```bash
# 認証エラー
curl -X POST http://localhost:8080/coach/comment \
  -H "Content-Type: application/json" \
  -d '{}'
# 期待: 401 Unauthorized

# 404エラー
curl http://localhost:8080/invalid-endpoint
# 期待: {"error":"Not Found"}
```

### 5. コンテナ停止・再起動
```bash
docker-compose down
docker-compose up -d
curl http://localhost:8080/health  # 正常に起動するか確認
```

### 注意事項
- Firestore Emulatorはデフォルトでコメントアウトされています（本番Firestore使用）
- Secret Manager / Firestoreへの接続は実際のFirebase IDトークンが必要です
- iOSアプリからのテストは実機が必須です（シミュレーターは音声機能非対応）

---

## 開発フロー

1. **バックエンドロジック開発**
   - ローカルDocker起動 → コード編集 → curlでテスト

2. **iOS統合テスト**
   - 開発環境にデプロイ → 実機iPhoneでテスト（DEBUG ビルド）

3. **本番リリース**
   - テスト完了後、本番環境にデプロイ（Release ビルド）

---

## ログ監視・エラー管理

### 構造化ログ

Winston + Cloud Logging Winstonを使用した構造化ログを実装。

**ログレベル:**
- `DEBUG` - 開発時のデバッグ情報
- `INFO` - 通常の処理フロー
- `WARN` - 警告（エラーではないが注意が必要）
- `ERROR` - エラー（即座に対応が必要）

**ログの確認:**
```bash
# ローカル（Docker）
docker-compose logs -f api

# Cloud Run
gcloud run services logs read kabeuchi-backend-dev --region asia-northeast1 --limit 50

# Cloud Logging Console
https://console.cloud.google.com/logs/query
```

### Error Reporting

Google Cloud Error Reportingを使用してエラーを自動集約。

**Error Reporting Console:**
```
https://console.cloud.google.com/errors
```

エラーが発生すると自動的に以下が記録されます：
- エラーメッセージ
- スタックトレース
- 発生頻度
- 影響を受けたユーザー数

### パフォーマンス監視

各リクエストのレスポンス時間を自動測定。

**遅いリクエストの閾値:**
- 5秒以上 → WARN ログ
- 10秒以上（外部API） → WARN ログ

**監視項目:**
- HTTPリクエストのレスポンス時間
- OpenAI API呼び出し時間（将来実装）
- Firestore書き込み時間（将来実装）

### Cloud Loggingアラート設定（推奨）

1. **ログベースメトリクスの作成**
   ```
   GCP Console → Cloud Logging → ログベースの指標
   指標名: error_count
   フィルタ: severity="ERROR"
   ```

2. **アラートポリシーの設定**
   ```
   GCP Console → Monitoring → アラート
   条件: error_count > 10（5分間）
   通知先: メール
   ```

---

## 参考リンク

- [Cloud Run ドキュメント](https://cloud.google.com/run/docs)
- [Firebase Admin SDK](https://firebase.google.com/docs/admin/setup)
- [OpenAI API](https://platform.openai.com/docs)
- [Cloud Logging](https://cloud.google.com/logging/docs)
- [Error Reporting](https://cloud.google.com/error-reporting/docs)
