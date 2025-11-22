import admin from 'firebase-admin';
import dotenv from 'dotenv';
import { fileURLToPath } from 'url';
import { dirname, join } from 'path';

const __filename = fileURLToPath(import.meta.url);
const __dirname = dirname(__filename);

dotenv.config({ path: join(__dirname, '..', '.env') });

// Firebase Admin初期化
if (!admin.apps.length) {
  admin.initializeApp({
    projectId: process.env.FIREBASE_PROJECT_ID || 'kabeuchi-backend',
  });
}

import {
  getUserState,
  initializeUserState,
  decrementFreeTrialUsage,
  incrementMonthlyUsage,
  resetMonthlyUsageIfNeeded,
  shouldResetMonthlyUsage,
  getAppConfig,
} from '../src/firestore.js';

const TEST_UID = `test-usage-limit-${Date.now()}`;

async function testUsageLimit() {
  try {
    console.log('=== 利用制限機能のテスト開始 ===\n');

    // Test 1: 初期化
    console.log('📋 Test 1: ユーザー状態初期化');
    await initializeUserState(TEST_UID);
    let userState = await getUserState(TEST_UID);
    console.log('✅ 初期状態:', {
      freeTrialRemaining: userState.freeTrialRemaining,
      subscriptionStatus: userState.subscriptionStatus,
    });

    // Test 2: 無料枠を3回消費
    console.log('\n📋 Test 2: 無料枠を3回消費');
    for (let i = 1; i <= 3; i++) {
      await decrementFreeTrialUsage(TEST_UID);
      userState = await getUserState(TEST_UID);
      console.log(`  ${i}回目: freeTrialRemaining = ${userState.freeTrialRemaining}`);
    }
    console.log('✅ 3回消費後:', {
      freeTrialRemaining: userState.freeTrialRemaining,
      freeTrialUsed: userState.freeTrialUsed,
    });

    // Test 3: 無料枠の残り確認
    console.log('\n📋 Test 3: 無料枠制限チェック');
    const config = await getAppConfig();
    const canUseFree = userState.freeTrialRemaining > 0;
    console.log(`✅ 利用可能: ${canUseFree} (残り: ${userState.freeTrialRemaining}/${config.freeTrialCount})`);

    // Test 4: サブスクライバーの月次利用
    console.log('\n📋 Test 4: サブスクライバーとして月次利用をシミュレート');
    const db = admin.firestore();
    await db.collection('userStates').doc(TEST_UID).update({
      subscriptionStatus: 'active',
      hasEverSubscribed: true,
    });

    for (let i = 1; i <= 3; i++) {
      await incrementMonthlyUsage(TEST_UID);
      userState = await getUserState(TEST_UID);
      console.log(`  ${i}回目: monthlyUsageCount = ${userState.monthlyUsageCount}`);
    }
    console.log('✅ 月次利用3回後:', {
      monthlyUsageCount: userState.monthlyUsageCount,
      monthlyLimit: userState.monthlyLimit,
    });

    // Test 5: 月次制限チェック
    console.log('\n📋 Test 5: 月次制限チェック');
    const canUseMonthly = userState.monthlyUsageCount < userState.monthlyLimit;
    console.log(`✅ 利用可能: ${canUseMonthly} (使用: ${userState.monthlyUsageCount}/${userState.monthlyLimit})`);

    // Test 6: 月跨ぎ判定
    console.log('\n📋 Test 6: 月跨ぎ判定');
    const needsReset = shouldResetMonthlyUsage(userState);
    console.log(`✅ リセット必要: ${needsReset} (currentMonth: ${userState.currentMonth})`);

    console.log('\n🎉 全てのテストが成功しました！');
    console.log('\n💡 テストユーザー:', TEST_UID);

  } catch (error) {
    console.error('❌ テスト中にエラーが発生しました:', error);
    process.exit(1);
  }
}

testUsageLimit();
