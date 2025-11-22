/**
 * Firebase ID Token 検証（本実装）
 *
 * Firebase Admin SDKを使ってIDトークンを検証し、ユーザー認証を行う
 */

import admin from 'firebase-admin';
import logger from './logger.js';

// Firebase Admin SDK の初期化（Cloud Run のデフォルト認証情報を使用）
if (!admin.apps.length) {
  admin.initializeApp({
    projectId: process.env.GCP_PROJECT || 'kabeuchi-backend',
  });
}

/**
 * Firebase ID Token を検証するミドルウェア
 *
 * @param {object} req - Expressリクエストオブジェクト
 * @param {object} res - Expressレスポンスオブジェクト
 * @param {function} next - 次のミドルウェアへ
 */
export async function verifyToken(req, res, next) {
  try {
    const authHeader = req.headers.authorization;

    logger.debug('Verifying Firebase token', {
      hasAuthHeader: !!authHeader,
    });

    // Authorization ヘッダーのチェック
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      logger.warn('Authentication failed - missing or invalid header', {
        path: req.path,
        method: req.method,
        ipAddress: req.ip,
      });
      return res.status(401).json({
        error: 'Unauthorized',
        message: 'Missing or invalid authorization header',
      });
    }

    // トークンを抽出
    const token = authHeader.split('Bearer ')[1];
    logger.debug('Token extracted', { tokenLength: token.length });

    // Firebase Admin SDK でトークン検証
    const decodedToken = await admin.auth().verifyIdToken(token);

    // 検証成功: req.uid に UID を設定
    req.uid = decodedToken.uid;
    req.user = decodedToken;

    logger.info('User authenticated', {
      userId: req.uid,
      path: req.path,
      method: req.method,
    });
    next();
  } catch (error) {
    logger.error('Firebase token verification failed', {
      error: error.message,
      code: error.code,
      path: req.path,
      method: req.method,
      ipAddress: req.ip,
    });

    // トークンが無効または期限切れ
    return res.status(401).json({
      error: 'Unauthorized',
      message: 'Invalid or expired token',
      details: error.message,
    });
  }
}

/**
 * ユニットテスト用のスタブ検証関数（開発環境のみ）
 *
 * @param {string} authHeader - Authorization ヘッダー
 * @returns {Promise<object>} - デコードされたトークン情報
 */
export async function verifyTokenStub(authHeader) {
  if (process.env.NODE_ENV === 'test') {
    console.log('[STUB] verifyToken: test mode, skipping verification');
    return { uid: 'test-user-id' };
  }

  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    throw new Error('Unauthorized: Missing or invalid token');
  }

  const token = authHeader.split('Bearer ')[1];
  const decodedToken = await admin.auth().verifyIdToken(token);
  return decodedToken;
}