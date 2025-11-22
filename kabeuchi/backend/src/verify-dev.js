/**
 * 開発環境用の認証スキップミドルウェア
 *
 * 環境変数 SKIP_AUTH=true の場合、認証をスキップします
 */

import { verifyToken } from './verify.js';

export function verifyTokenDev(req, res, next) {
  // 環境変数でスキップ判定
  if (process.env.SKIP_AUTH === 'true') {
    console.log('[AUTH] SKIP_AUTH=true: bypassing authentication');
    req.uid = 'dev-user-id';
    req.user = { uid: 'dev-user-id' };
    return next();
  }

  // 通常の認証
  return verifyToken(req, res, next);
}