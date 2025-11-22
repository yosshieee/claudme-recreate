#!/bin/bash

# Cloud Run URL を取得
SERVICE_URL=$(gcloud run services describe kabeuchi-api \
  --region asia-northeast1 \
  --format='value(status.url)')

echo "=== Kabeuchi API Test ==="
echo "Service URL: $SERVICE_URL"
echo ""

# IDトークンを先に取得
echo "Getting ID Token..."
ID_TOKEN=$(gcloud auth print-identity-token)
echo ""

# 1. ヘルスチェック（認証あり）
echo "1. Testing /health endpoint (with auth)..."
curl -s -H "Authorization: Bearer ${ID_TOKEN}" "${SERVICE_URL}/health" | jq .
echo ""

# 2. /coach/comment のテスト（要認証）
echo "2. Testing /coach/comment endpoint..."

curl -s -X POST "${SERVICE_URL}/coach/comment" \
  -H "Content-Type: application/json" \
  -H "Authorization: Bearer ${ID_TOKEN}" \
  -d '{
    "text": "新しいプロジェクトを始めたいけど、何から手をつけていいかわからない",
    "sessionId": "test-session-001"
  }' | jq .

echo ""
echo "=== Test completed ==="