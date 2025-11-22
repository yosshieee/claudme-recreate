import express from 'express';
import { DateTime } from 'luxon';
import { verifyToken } from './verify.js';
import { generateCoachComment, generateSummary } from './openai.js';
import {
  saveToFirestore,
  saveUserProfile,
  getUserProfile,
  getUserState,
  initializeUserState,
  decrementFreeTrialUsage,
  incrementMonthlyUsage,
  resetMonthlyUsageIfNeeded,
  shouldResetMonthlyUsage,
  updateSubscriptionStatus,
  getAppConfig,
} from './firestore.js';

const router = express.Router();

/**
 * 共通: 利用制限チェック
 * @returns { allowed: boolean, errorType: string|null, resetDate: string|null, userState: object }
 */
async function checkUsageLimit(uid) {
  // ユーザー状態取得または初期化
  let userState = await getUserState(uid);
  if (!userState) {
    await initializeUserState(uid);
    userState = await getUserState(uid);
  }

  // 月跨ぎチェック・リセット
  if (shouldResetMonthlyUsage(userState)) {
    await resetMonthlyUsageIfNeeded(uid);
    userState = await getUserState(uid);
  }

  // サーバ側で期限切れ判定（セーフティネット）
  if (userState.subscriptionStatus === 'active' && userState.subscriptionExpiresAt) {
    const expiresAt = DateTime.fromISO(userState.subscriptionExpiresAt, { zone: 'Asia/Tokyo' });
    const now = DateTime.now().setZone('Asia/Tokyo');

    if (now > expiresAt) {
      console.log(`[USER_STATE] Subscription expired for ${uid}, correcting to 'expired'`);
      await updateSubscriptionStatus(uid, {
        subscriptionStatus: 'expired',
        subscriptionExpiresAt: userState.subscriptionExpiresAt,
        originalTransactionId: userState.originalTransactionId,
        hasEverSubscribed: userState.hasEverSubscribed,
        subscriptionPlatform: userState.subscriptionPlatform,
      });
      userState.subscriptionStatus = 'expired';
    }
  }

  // 利用可否判定
  let allowed = false;
  let errorType = null;
  let resetDate = null;

  if (userState.subscriptionStatus === 'active') {
    if (userState.monthlyUsageCount < userState.monthlyLimit) {
      allowed = true;
    } else {
      errorType = 'MONTHLY_LIMIT_REACHED';
      resetDate = getNextMonthResetDateJST();
    }
  } else if (userState.hasEverSubscribed) {
    errorType = 'SUBSCRIPTION_EXPIRED';
  } else {
    if (userState.freeTrialRemaining > 0) {
      allowed = true;
    } else {
      errorType = 'FREE_TRIAL_ENDED';
    }
  }

  return { allowed, errorType, resetDate, userState };
}

function getNextMonthResetDateJST() {
  return DateTime.now()
    .setZone('Asia/Tokyo')
    .plus({ months: 1 })
    .startOf('month')
    .toISO();
}

function getErrorMessage(errorType) {
  switch (errorType) {
    case 'FREE_TRIAL_ENDED':
      return '無料枠（20回）を使い切りました。サブスクに加入して続けることができます。';
    case 'MONTHLY_LIMIT_REACHED':
      return '今月のやりとり上限（100回）に達しました。来月1日（JST）に自動リセットされます。';
    case 'SUBSCRIPTION_EXPIRED':
      return 'サブスクが期限切れです。再加入して利用を再開できます。';
    default:
      return '利用制限に達しました。';
  }
}

function calculateUsageInfo(userState) {
  if (userState.subscriptionStatus === 'active') {
    return {
      remainingCount: userState.monthlyLimit - userState.monthlyUsageCount,
      limitType: 'monthly',
      resetDate: getNextMonthResetDateJST(),
    };
  } else {
    return {
      remainingCount: userState.freeTrialRemaining,
      limitType: 'freeTrial',
      resetDate: null,
    };
  }
}

/**
 * GET /health
 * ヘルスチェックエンドポイント
 */
router.get('/health', (req, res) => {
  res.json({
    ok: true,
    timestamp: new Date().toISOString(),
    service: 'kabeuchi-api',
  });
});

/**
 * POST /coach/comment
 * AIコーチの短文応答生成（利用制限チェック + カウント増加）
 */
router.post('/coach/comment', verifyToken, async (req, res, next) => {
  try {
    const { text, sessionId, conversationHistory } = req.body;

    // バリデーション
    if (!text || typeof text !== 'string') {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'text is required and must be a string',
      });
    }

    if (!sessionId || typeof sessionId !== 'string') {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'sessionId is required and must be a string',
      });
    }

    // 利用制限チェック
    const { allowed, errorType, resetDate, userState } = await checkUsageLimit(req.uid);

    // 不正利用検知ログ（全リクエスト記録）
    const logData = {
      uid: req.uid,
      subscriptionStatus: userState.subscriptionStatus,
      freeTrialRemaining: userState.freeTrialRemaining,
      monthlyUsageCount: userState.monthlyUsageCount,
      ip: req.headers['x-forwarded-for'] || req.ip || 'unknown',
      userAgent: req.headers['user-agent'] || 'unknown',
      allowed,
      errorType: errorType || null,
    };
    console.log(`[USAGE_LOG] ${JSON.stringify(logData)}`);

    if (!allowed) {
      return res.status(403).json({
        error: errorType,
        message: getErrorMessage(errorType),
        resetDate: resetDate,
      });
    }

    // OpenAI API呼び出し
    const reply = await generateCoachComment(text, conversationHistory);

    // Firestore保存
    await saveToFirestore(sessionId, {
      uid: req.uid,
      userMessage: text,
      coachReply: reply,
      timestamp: new Date().toISOString(),
    });

    // カウンタ更新（成功時のみ、アトミック操作）
    if (userState.subscriptionStatus === 'active') {
      await incrementMonthlyUsage(req.uid);
    } else {
      await decrementFreeTrialUsage(req.uid);
    }

    // 最新状態を再取得して残り回数を計算
    const updatedState = await getUserState(req.uid);
    const usageInfo = calculateUsageInfo(updatedState);

    // レスポンス
    res.json({
      reply,
      timestamp: new Date().toISOString(),
      usageInfo,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /coach/summary
 * 長文要約生成
 */
router.post('/coach/summary', verifyToken, async (req, res, next) => {
  try {
    const { conversationText, sessionId } = req.body;

    if (!conversationText || typeof conversationText !== 'string') {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'conversationText is required',
      });
    }

    if (!sessionId || typeof sessionId !== 'string') {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'sessionId is required',
      });
    }

    // 要約を生成
    const summary = await generateSummary(conversationText);

    // Firestoreに要約を保存（認証されたユーザーのUIDを含める）
    await saveToFirestore(sessionId, {
      uid: req.uid, // verifyToken ミドルウェアで設定されたUID
      summary,
      timestamp: new Date().toISOString(),
    });

    res.json({
      summary,
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /profile
 * ユーザープロファイル（ニックネーム）保存
 *
 * リクエスト:
 * {
 *   "nickname": "ユーザーのニックネーム"
 * }
 *
 * レスポンス:
 * {
 *   "success": true,
 *   "timestamp": "ISO8601形式"
 * }
 */
router.post('/profile', verifyToken, async (req, res, next) => {
  try {
    const { nickname } = req.body;

    // バリデーション
    if (nickname === undefined || nickname === null) {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'nickname is required',
      });
    }

    if (typeof nickname !== 'string') {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'nickname must be a string',
      });
    }

    // Firestoreに保存
    await saveUserProfile(req.uid, { nickname });

    res.json({
      success: true,
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /profile
 * ユーザープロファイル取得
 *
 * レスポンス:
 * {
 *   "nickname": "ニックネーム",
 *   "createdAt": "ISO8601形式",
 *   "updatedAt": "ISO8601形式"
 * }
 * または
 * {
 *   "nickname": null
 * }
 */
router.get('/profile', verifyToken, async (req, res, next) => {
  try {
    const profile = await getUserProfile(req.uid);

    if (!profile) {
      return res.json({
        nickname: null,
      });
    }

    res.json({
      nickname: profile.nickname,
      createdAt: profile.createdAt,
      updatedAt: profile.updatedAt,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /user/state
 * ユーザー状態取得（自動初期化）
 */
router.get('/user/state', verifyToken, async (req, res, next) => {
  try {
    let userState = await getUserState(req.uid);

    // なければ自動作成（iOS側が常に有効な状態を取得できる）
    if (!userState) {
      await initializeUserState(req.uid);
      userState = await getUserState(req.uid);
    }

    res.json({
      freeTrialRemaining: userState.freeTrialRemaining,
      freeTrialUsed: userState.freeTrialUsed,
      subscriptionStatus: userState.subscriptionStatus,
      hasEverSubscribed: userState.hasEverSubscribed,
      subscriptionExpiresAt: userState.subscriptionExpiresAt,
      monthlyUsageCount: userState.monthlyUsageCount,
      monthlyLimit: userState.monthlyLimit,
      currentMonth: userState.currentMonth,
      planVersion: userState.planVersion,
    });
  } catch (error) {
    next(error);
  }
});

/**
 * POST /subscription/update
 * サブスク状態更新（iOS側から送信）
 */
router.post('/subscription/update', verifyToken, async (req, res, next) => {
  try {
    const { subscriptionStatus, expiresAt, originalTransactionId } = req.body;

    // バリデーション
    if (!['none', 'active', 'expired', 'grace_period'].includes(subscriptionStatus)) {
      return res.status(400).json({
        error: 'Bad Request',
        message: 'Invalid subscriptionStatus',
      });
    }

    // ユーザー状態取得
    let userState = await getUserState(req.uid);
    if (!userState) {
      await initializeUserState(req.uid);
      userState = await getUserState(req.uid);
    }

    // サブスク状態更新
    const hasEverSubscribed =
      userState.hasEverSubscribed ||
      subscriptionStatus === 'active' ||
      subscriptionStatus === 'grace_period';

    await updateSubscriptionStatus(req.uid, {
      subscriptionStatus,
      subscriptionExpiresAt: expiresAt,
      originalTransactionId,
      hasEverSubscribed,
      subscriptionPlatform: 'ios',
    });

    res.json({
      success: true,
      timestamp: new Date().toISOString(),
    });
  } catch (error) {
    next(error);
  }
});

/**
 * GET /config
 * アプリ設定情報を取得（認証不要）
 */
router.get('/config', async (req, res, next) => {
  try {
    const config = await getAppConfig();

    // クライアントに公開する情報のみ返す
    res.json({
      freeTrialCount: config.freeTrialCount,
      monthlyLimit: config.monthlyLimit,
      subscriptionPrice: config.subscriptionPrice,
      subscriptionProductId: config.subscriptionProductId,
      planVersion: config.planVersion,
    });
  } catch (error) {
    next(error);
  }
});

export default router;