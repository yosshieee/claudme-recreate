/**
 * ユーザー状態管理機能のテストスクリプト
 */

import admin from 'firebase-admin';
import {
  getAppConfig,
  getUserState,
  initializeUserState,
  decrementFreeTrialUsage,
  incrementMonthlyUsage,
} from '../src/firestore.js';

// Firebase Admin SDK 初期化
if (!admin.apps.length) {
  admin.initializeApp({
    projectId: 'kabeuchi-backend',
  });
}

async function test() {
  try {
    console.log('=== ユーザー状態管理機能のテスト開始 ===\n');

    // 1. appConfig取得
    console.log('📋 Test 1: appConfig取得');
    const config = await getAppConfig();
    console.log('✅ Config:', config);
    console.log('');

    // 2. ユーザー状態初期化
    const testUid = `test-user-${Date.now()}`;
    console.log(`👤 Test 2: ユーザー状態初期化 (uid: ${testUid})`);
    await initializeUserState(testUid);
    console.log('✅ 初期化完了');
    console.log('');

    // 3. ユーザー状態取得
    console.log('📥 Test 3: ユーザー状態取得');
    let userState = await getUserState(testUid);
    console.log('✅ User State:', JSON.stringify(userState, null, 2));
    console.log('');

    // 4. 無料枠を1減らす
    console.log('➖ Test 4: 無料枠を1減らす');
    await decrementFreeTrialUsage(testUid);
    userState = await getUserState(testUid);
    console.log('✅ After decrement:', {
      freeTrialRemaining: userState.freeTrialRemaining,
      freeTrialUsed: userState.freeTrialUsed,
    });
    console.log('');

    // 5. もう一度無料枠を1減らす（アトミック操作のテスト）
    console.log('➖ Test 5: 無料枠をさらに1減らす（アトミック操作テスト）');
    await decrementFreeTrialUsage(testUid);
    userState = await getUserState(testUid);
    console.log('✅ After 2nd decrement:', {
      freeTrialRemaining: userState.freeTrialRemaining,
      freeTrialUsed: userState.freeTrialUsed,
    });
    console.log('');

    // 6. 月次利用回数を増やす
    console.log('➕ Test 6: 月次利用回数を増やす');
    await incrementMonthlyUsage(testUid);
    userState = await getUserState(testUid);
    console.log('✅ After increment:', {
      monthlyUsageCount: userState.monthlyUsageCount,
    });
    console.log('');

    // 7. 最終状態確認
    console.log('📊 Test 7: 最終状態確認');
    console.log('✅ Final User State:');
    console.log(`  - freeTrialRemaining: ${userState.freeTrialRemaining} (期待値: 18)`);
    console.log(`  - freeTrialUsed: ${userState.freeTrialUsed} (期待値: 2)`);
    console.log(`  - monthlyUsageCount: ${userState.monthlyUsageCount} (期待値: 1)`);
    console.log(`  - subscriptionStatus: ${userState.subscriptionStatus} (期待値: none)`);
    console.log(`  - hasEverSubscribed: ${userState.hasEverSubscribed} (期待値: false)`);
    console.log(`  - monthlyLimit: ${userState.monthlyLimit} (期待値: 100)`);
    console.log('');

    // 検証
    const allTestsPassed =
      userState.freeTrialRemaining === 18 &&
      userState.freeTrialUsed === 2 &&
      userState.monthlyUsageCount === 1 &&
      userState.subscriptionStatus === 'none' &&
      userState.hasEverSubscribed === false &&
      userState.monthlyLimit === 100;

    if (allTestsPassed) {
      console.log('🎉 全てのテストが成功しました！');
    } else {
      console.log('❌ テストが失敗しました。期待値と異なる値があります。');
      process.exit(1);
    }
  } catch (error) {
    console.error('❌ テスト中にエラーが発生しました:', error);
    process.exit(1);
  }

  process.exit(0);
}

test();
