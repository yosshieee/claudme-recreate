#!/bin/bash

# プロジェクトIDを設定
PROJECT_ID="kabeuchi-backend"
PROJECT_NUMBER=$(gcloud projects describe $PROJECT_ID --format='value(projectNumber)')

echo "Project ID: $PROJECT_ID"
echo "Project Number: $PROJECT_NUMBER"

# Cloud Buildサービスアカウントに必要な権限を付与
echo "Setting IAM permissions for Cloud Build..."

gcloud projects add-iam-policy-binding $PROJECT_ID \
  --member="serviceAccount:${PROJECT_NUMBER}@cloudbuild.gserviceaccount.com" \
  --role="roles/storage.admin"

gcloud projects add-iam-policy-binding $PROJECT_ID \
  --member="serviceAccount:${PROJECT_NUMBER}-compute@developer.gserviceaccount.com" \
  --role="roles/storage.admin"

echo "Permissions updated successfully!"
echo "Now you can retry the deployment with:"
echo "gcloud run deploy kabeuchi-api --source . --region asia-northeast1 --allow-unauthenticated"