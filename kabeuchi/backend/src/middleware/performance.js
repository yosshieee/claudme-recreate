/**
 * パフォーマンス監視ミドルウェア
 *
 * リクエストのレスポンス時間を測定し、遅いリクエストを警告する
 */

import logger from '../logger.js';

// 遅いリクエストの閾値（ミリ秒）
const SLOW_REQUEST_THRESHOLD = 5000; // 5秒

/**
 * レスポンス時間を測定するミドルウェア
 */
export function performanceMiddleware(req, res, next) {
  const startTime = Date.now();

  // レスポンス完了時にログ出力
  res.on('finish', () => {
    const duration = Date.now() - startTime;

    logger.info('Request completed', {
      method: req.method,
      path: req.path,
      statusCode: res.statusCode,
      duration: duration,
      userId: req.uid,
    });

    // 遅いリクエストを警告
    if (duration > SLOW_REQUEST_THRESHOLD) {
      logger.warn('Slow request detected', {
        method: req.method,
        path: req.path,
        duration: duration,
        userId: req.uid,
      });
    }
  });

  next();
}

/**
 * 外部API呼び出しの時間を測定するヘルパー関数
 *
 * @param {string} apiName - API名（例: 'OpenAI', 'Firestore'）
 * @param {Function} fn - 実行する非同期関数
 * @returns {Promise} - 実行結果
 */
export async function measureApiCall(apiName, fn) {
  const startTime = Date.now();

  try {
    const result = await fn();
    const duration = Date.now() - startTime;

    logger.info(`${apiName} API call completed`, {
      api: apiName,
      duration: duration,
      success: true,
    });

    // 10秒以上かかったら警告
    if (duration > 10000) {
      logger.warn(`${apiName} API slow response`, {
        api: apiName,
        duration: duration,
      });
    }

    return result;
  } catch (error) {
    const duration = Date.now() - startTime;

    logger.error(`${apiName} API call failed`, {
      api: apiName,
      duration: duration,
      error: error.message,
      success: false,
    });

    throw error;
  }
}

export default { performanceMiddleware, measureApiCall };
