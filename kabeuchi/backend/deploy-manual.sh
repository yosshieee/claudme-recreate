#!/bin/bash

# プロジェクト設定
PROJECT_ID="kabeuchi-backend"
REGION="asia-northeast1"
SERVICE_NAME="kabeuchi-api"
IMAGE_NAME="gcr.io/${PROJECT_ID}/${SERVICE_NAME}"

echo "=== Manual deployment to Cloud Run ==="
echo "Project: $PROJECT_ID"
echo "Region: $REGION"
echo "Service: $SERVICE_NAME"
echo ""

# 1. Dockerイメージをビルド（amd64/linux用）
echo "Step 1: Building Docker image for amd64/linux..."
docker build --platform linux/amd64 -t ${IMAGE_NAME}:latest .

if [ $? -ne 0 ]; then
  echo "Error: Docker build failed"
  exit 1
fi

# 2. GCRへプッシュ（gcloud auth configure-dockerが必要）
echo ""
echo "Step 2: Configuring Docker for GCR..."
gcloud auth configure-docker

echo ""
echo "Step 3: Pushing image to Google Container Registry..."
docker push ${IMAGE_NAME}:latest

if [ $? -ne 0 ]; then
  echo "Error: Docker push failed"
  exit 1
fi

# 3. Cloud Runへデプロイ
echo ""
echo "Step 4: Deploying to Cloud Run..."
gcloud run deploy ${SERVICE_NAME} \
  --image ${IMAGE_NAME}:latest \
  --region ${REGION} \
  --platform managed \
  --allow-unauthenticated \
  --max-instances 10 \
  --memory 512Mi \
  --timeout 60s

if [ $? -eq 0 ]; then
  echo ""
  echo "=== Deployment successful! ==="
  echo "Service URL:"
  gcloud run services describe ${SERVICE_NAME} --region ${REGION} --format 'value(status.url)'
else
  echo ""
  echo "Error: Cloud Run deployment failed"
  exit 1
fi