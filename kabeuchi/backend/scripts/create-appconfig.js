/**
 * Firestoreに appConfig ドキュメントを作成するスクリプト
 */

import admin from 'firebase-admin';
import { getFirestore } from 'firebase-admin/firestore';

// Firebase Admin SDK 初期化（既に初期化されている場合はスキップ）
if (!admin.apps.length) {
  admin.initializeApp({
    projectId: 'kabeuchi-backend',
  });
}

async function createAppConfig() {
  try {
    const db = getFirestore();
    const configRef = db.collection('appConfig').doc('default');

    // appConfig ドキュメントを作成
    await configRef.set({
      freeTrialCount: 2, // デバッグ用: 2回に設定
      monthlyLimit: 100,
      subscriptionPrice: 500,
      subscriptionProductId: 'com.kabeuchi.premium.monthly',
      planVersion: 'v1',
      updatedAt: '2025-11-15T00:00:00.000Z',
    });

    console.log('✅ appConfig ドキュメントを作成しました');

    // 確認のため取得
    const doc = await configRef.get();
    console.log('📄 作成されたドキュメント:', doc.data());
  } catch (error) {
    console.error('❌ エラーが発生しました:', error);
    process.exit(1);
  }

  process.exit(0);
}

createAppConfig();
