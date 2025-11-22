# ドキュメント更新ガイド

バックエンドの設定やコードを変更したときに、ドキュメントを更新するタイミングと方法を記載します。

---

## 📋 更新トリガー一覧

| 変更内容 | 更新すべきドキュメント | 更新タイミング |
|---------|---------------------|--------------|
| **新しいCloud Runサービス追加** | `README.md`の環境設定セクション | サービス作成直後 |
| **環境変数・Secret追加** | `README.md`のSecret Managerセクション | Secret作成直後 |
| **新しいAPIエンドポイント追加** | `README.md` + `.claude.md` | エンドポイント実装完了時 |
| **デプロイ手順変更** | `README.md`のデプロイ手順セクション | 手順変更直後 |
| **Docker設定変更** | `README.md`のローカル開発セクション | docker-compose.yml編集後 |
| **新しいGCP API有効化** | `README.md`の初回セットアップ | API有効化後 |
| **IAM権限追加** | `README.md`のIAM権限設定 | 権限追加直後 |
| **新しいトラブル発生・解決** | `README.md`のトラブルシューティング | 解決直後 |
| **Firestoreスキーマ変更** | `.claude.md`のFirestoreデータ構造 | スキーマ変更直後 |
| **フェーズ完了（P7, P8...）** | `.claude.md`の実装完了フェーズ | フェーズ完了時 |

---

## 🤖 Claude Codeへの指示プロンプト

### 1. Cloud Runサービス追加時

```
kabeuchi-backend-stgという新しいCloud Runサービスを作成しました。
backend/README.mdの環境設定セクションを更新してください。
```

### 2. Secret追加時

```
SENDGRID_API_KEYというSecretをSecret Managerに追加しました。
backend/README.mdのSecret Managerセクションに追記してください。
```

### 3. APIエンドポイント追加時

```
/coach/feedbackという新しいエンドポイントを追加しました。
backend/README.mdと.claude.mdのAPI仕様セクションを更新してください。
```

### 4. Docker設定変更時

```
docker-compose.ymlにRedisコンテナを追加しました。
backend/README.mdのローカル開発セクションを更新してください。
```

### 5. トラブル解決時

```
「Error: ECONNREFUSED」エラーが発生し、Firestore Emulatorの起動で解決しました。
backend/README.mdのトラブルシューティングに追加してください。
```

### 6. Firestoreスキーマ変更時

```
thinkingHistoriesコレクションにtagsフィールドを追加しました。
.claude.mdのFirestoreデータ構造セクションを更新してください。
```

### 7. デプロイ手順変更時

```
デプロイ時に--max-instances=10を指定するようにしました。
backend/README.mdのデプロイ手順セクションを更新してください。
```

---

## 🔄 定期的な見直し

### 月次レビュー（推奨）

毎月1回、以下を確認してドキュメントを更新:

```
backend/README.mdとDOCS_UPDATE_GUIDE.mdを確認して、
以下の点で古くなっている箇所がないかチェック・更新してください:

1. URLやサービス名が現在の環境と一致しているか
2. トラブルシューティングに新しい事例を追加すべきか
3. 開発フローが実際の運用と一致しているか
```

---

## 📝 更新の優先度

| 優先度 | タイミング | 対象 |
|--------|----------|------|
| **高** | 変更直後（5分以内） | 環境設定、デプロイ手順、トラブルシューティング |
| **中** | 1日以内 | API仕様、Firestoreスキーマ |
| **低** | 週次・月次 | 開発フロー、参考リンク |

---

## ⚠️ 更新を忘れやすいケース

### ケース1: 緊急対応で設定変更したとき

**対策:** 対応完了後、必ずドキュメント更新タスクを作成

```
緊急でIAM権限を追加しました。
今すぐbackend/README.mdを更新してください。
```

### ケース2: 試行錯誤で複数の変更をしたとき

**対策:** 作業完了後、変更内容をリストアップしてから一括更新

```
以下の変更を行いました。backend/README.mdを一括更新してください:
- Secret Managerに STRIPE_API_KEY 追加
- Cloud Run環境変数に STRIPE_WEBHOOK_SECRET 追加
- IAM権限に roles/cloudtasks.enqueuer 追加
```

### ケース3: 開発環境のみで試した設定

**対策:** 本番環境にも適用したタイミングでドキュメント化

```
開発環境で試していたFirestore Emulator設定を本番運用に追加しました。
backend/README.mdのローカル開発セクションを更新してください。
```

---

## ✅ 更新チェックリスト

新機能追加・設定変更時に使用:

- [ ] `backend/README.md` の該当セクション更新
- [ ] `.claude.md` の実装履歴に追記（必要に応じて）
- [ ] `DOCS_UPDATE_GUIDE.md` に新しいトリガー追加（必要に応じて）
- [ ] 変更内容をコミットメッセージに明記

---

## 📌 このガイド自体の更新

新しいドキュメント更新パターンが見つかったら、このガイドにも追加してください。

**指示例:**
```
「Error: Rate limit exceeded」の解決策をREADME.mdに追加しました。
DOCS_UPDATE_GUIDE.mdのトリガー一覧にも追記してください。
```
