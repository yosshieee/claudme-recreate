/**
 * Firestore データ保存（本実装）
 *
 * Firebase Admin SDK を使用してFirestoreにデータを保存・取得
 *
 * データ構造:
 * - thinkingHistories/{sessionId} - セッションのメタデータと要約
 *   - fields: uid, summary, createdAt, updatedAt
 * - thinkingHistories/{sessionId}/turns - 会話のターン（サブコレクション）
 *   - fields: uid, text (userMessage), reply (coachReply), ts (timestamp)
 */

import { getFirestore } from 'firebase-admin/firestore';
import { DateTime } from 'luxon';
import admin from 'firebase-admin';

/**
 * Firestoreにセッションデータを保存
 *
 * @param {string} sessionId - セッションID
 * @param {object} data - 保存するデータ
 * @param {string} data.uid - ユーザーID（オプション、認証から取得）
 * @returns {Promise<void>}
 */
export async function saveToFirestore(sessionId, data) {
  try {
    const db = getFirestore();
    const sessionRef = db.collection('thinkingHistories').doc(sessionId);

    // メッセージ保存の場合（turnsサブコレクションに追加）
    if (data.userMessage && data.coachReply) {
      // 1. セッションドキュメントが存在しない場合は作成
      const sessionDoc = await sessionRef.get();
      if (!sessionDoc.exists) {
        await sessionRef.set({
          uid: data.uid || 'anonymous',
          createdAt: new Date().toISOString(),
          updatedAt: new Date().toISOString(),
        });
        console.log(`[FIRESTORE] Created new session: ${sessionId}`);
      } else {
        // セッションが既に存在する場合はupdatedAtのみ更新
        await sessionRef.update({
          updatedAt: new Date().toISOString(),
        });
      }

      // 2. turnsサブコレクションに新しいターンを追加
      await sessionRef.collection('turns').add({
        uid: data.uid || 'anonymous',
        text: data.userMessage,
        reply: data.coachReply,
        ts: data.timestamp || new Date().toISOString(),
      });

      console.log(`[FIRESTORE] Saved turn to session: ${sessionId}`);

      // 3. ターン数をカウント（8件以上で要約生成トリガー用）
      const turnsSnapshot = await sessionRef.collection('turns').get();
      console.log(`[FIRESTORE] Total turns in session ${sessionId}: ${turnsSnapshot.size}`);
    }
    // 要約保存の場合（セッションドキュメントのsummaryフィールドを更新）
    else if (data.summary) {
      // セッションドキュメントが存在しない場合は作成、存在する場合はマージ
      await sessionRef.set(
        {
          uid: data.uid || 'anonymous',
          summary: data.summary,
          updatedAt: new Date().toISOString(),
        },
        { merge: true }
      );

      console.log(`[FIRESTORE] Saved summary to session: ${sessionId}, length: ${data.summary.length} chars`);
    }
  } catch (error) {
    console.error('[FIRESTORE] Error saving to Firestore:', error.message);
    console.error('[FIRESTORE] Error details:', error);
    throw new Error('Failed to save to Firestore');
  }
}

/**
 * Firestoreからセッションデータを取得
 *
 * @param {string} sessionId - セッションID
 * @returns {Promise<object>} - { session: object, turns: array }
 */
export async function getFromFirestore(sessionId) {
  try {
    const db = getFirestore();
    const sessionRef = db.collection('thinkingHistories').doc(sessionId);
    const sessionDoc = await sessionRef.get();

    if (!sessionDoc.exists) {
      console.log(`[FIRESTORE] Session not found: ${sessionId}`);
      return { session: null, turns: [] };
    }

    const sessionData = sessionDoc.data();

    // turnsサブコレクションを取得（タイムスタンプ順にソート）
    const turnsSnapshot = await sessionRef.collection('turns').orderBy('ts', 'asc').get();
    const turns = turnsSnapshot.docs.map((doc) => ({
      id: doc.id,
      ...doc.data(),
    }));

    console.log(`[FIRESTORE] Retrieved session: ${sessionId}, turns: ${turns.length}, has summary: ${!!sessionData.summary}`);
    return { session: sessionData, turns };
  } catch (error) {
    console.error('[FIRESTORE] Error getting from Firestore:', error.message);
    throw new Error('Failed to get from Firestore');
  }
}

/**
 * ユーザープロファイルをFirestoreに保存
 *
 * @param {string} uid - ユーザーID（Firebase認証のUID）
 * @param {object} data - 保存するプロファイルデータ
 * @param {string} data.nickname - ニックネーム
 * @returns {Promise<void>}
 */
export async function saveUserProfile(uid, data) {
  try {
    const db = getFirestore();
    const profileRef = db.collection('userProfiles').doc(uid);

    await profileRef.set(
      {
        nickname: data.nickname,
        updatedAt: new Date().toISOString(),
      },
      { merge: true }
    );

    // 初回保存時はcreatedAtも設定
    const profileDoc = await profileRef.get();
    if (!profileDoc.data().createdAt) {
      await profileRef.update({
        createdAt: new Date().toISOString(),
      });
    }

    console.log(`[FIRESTORE] Saved user profile: uid=${uid}, nickname=${data.nickname}`);
  } catch (error) {
    console.error('[FIRESTORE] Error saving user profile:', error.message);
    console.error('[FIRESTORE] Error details:', error);
    throw new Error('Failed to save user profile');
  }
}

/**
 * ユーザープロファイルをFirestoreから取得
 *
 * @param {string} uid - ユーザーID（Firebase認証のUID）
 * @returns {Promise<object|null>} - プロファイルデータ、存在しない場合はnull
 */
export async function getUserProfile(uid) {
  try {
    const db = getFirestore();
    const profileRef = db.collection('userProfiles').doc(uid);
    const profileDoc = await profileRef.get();

    if (!profileDoc.exists) {
      console.log(`[FIRESTORE] User profile not found: uid=${uid}`);
      return null;
    }

    const profileData = profileDoc.data();
    console.log(`[FIRESTORE] Retrieved user profile: uid=${uid}, nickname=${profileData.nickname}`);
    return profileData;
  } catch (error) {
    console.error('[FIRESTORE] Error getting user profile:', error.message);
    throw new Error('Failed to get user profile');
  }
}

// ==================== JST月跨ぎ判定 ====================

function getCurrentMonthJST() {
  return DateTime.now().setZone('Asia/Tokyo').toFormat('yyyy-LL');
}

function shouldResetMonthlyUsage(userState) {
  const currentMonth = getCurrentMonthJST();
  return userState.currentMonth !== currentMonth;
}

// ==================== appConfig 管理 ====================

let cachedAppConfig = null;

export async function getAppConfig() {
  if (cachedAppConfig) {
    return cachedAppConfig;
  }

  const db = getFirestore();
  const docRef = db.collection('appConfig').doc('default');
  const doc = await docRef.get();

  if (!doc.exists) {
    console.error('[APP_CONFIG] Config not found, using defaults');
    cachedAppConfig = {
      freeTrialCount: 20,
      monthlyLimit: 100,
      subscriptionPrice: 500,
      subscriptionProductId: 'com.tomogaku.kabeuchi.premium.monthly',
      planVersion: 'v1',
    };
  } else {
    cachedAppConfig = doc.data();
    console.log('[APP_CONFIG] Loaded:', cachedAppConfig);
  }

  return cachedAppConfig;
}

// ==================== ユーザー状態管理 ====================

export async function getUserState(uid) {
  const db = getFirestore();
  const docRef = db.collection('userStates').doc(uid);
  const doc = await docRef.get();

  if (!doc.exists) {
    return null;
  }

  return doc.data();
}

export async function initializeUserState(uid) {
  const config = await getAppConfig();

  const db = getFirestore();
  const docRef = db.collection('userStates').doc(uid);
  await docRef.set({
    uid,
    freeTrialRemaining: config.freeTrialCount,
    freeTrialUsed: 0,
    subscriptionStatus: 'none',
    hasEverSubscribed: false,
    subscriptionExpiresAt: null,
    subscriptionPlatform: null,
    originalTransactionId: null,
    currentMonth: getCurrentMonthJST(),
    monthlyUsageCount: 0,
    monthlyLimit: config.monthlyLimit,
    createdAt: new Date().toISOString(),
    updatedAt: new Date().toISOString(),
    planVersion: config.planVersion,
  });

  console.log(`[USER_STATE] Initialized user ${uid} with config version ${config.planVersion}`);
}

export async function decrementFreeTrialUsage(uid) {
  const db = getFirestore();
  const docRef = db.collection('userStates').doc(uid);
  await docRef.update({
    freeTrialRemaining: admin.firestore.FieldValue.increment(-1),
    freeTrialUsed: admin.firestore.FieldValue.increment(1),
    updatedAt: new Date().toISOString(),
  });
  console.log(`[USER_STATE] Decremented free trial for ${uid}`);
}

export async function incrementMonthlyUsage(uid) {
  const db = getFirestore();
  const docRef = db.collection('userStates').doc(uid);
  await docRef.update({
    monthlyUsageCount: admin.firestore.FieldValue.increment(1),
    updatedAt: new Date().toISOString(),
  });
  console.log(`[USER_STATE] Incremented monthly usage for ${uid}`);
}

export async function resetMonthlyUsageIfNeeded(uid) {
  const currentMonth = getCurrentMonthJST();
  const db = getFirestore();
  const docRef = db.collection('userStates').doc(uid);
  await docRef.update({
    currentMonth,
    monthlyUsageCount: 0,
    updatedAt: new Date().toISOString(),
  });
  console.log(`[USER_STATE] Reset monthly usage for ${uid} to month ${currentMonth}`);
}

export async function updateSubscriptionStatus(uid, options) {
  const db = getFirestore();
  const docRef = db.collection('userStates').doc(uid);
  await docRef.update({
    subscriptionStatus: options.subscriptionStatus,
    subscriptionExpiresAt: options.subscriptionExpiresAt || null,
    originalTransactionId: options.originalTransactionId || null,
    hasEverSubscribed: options.hasEverSubscribed,
    subscriptionPlatform: options.subscriptionPlatform || null,
    updatedAt: new Date().toISOString(),
  });
  console.log(`[USER_STATE] Updated subscription status for ${uid}: ${options.subscriptionStatus}`);
}

export { getCurrentMonthJST, shouldResetMonthlyUsage };