/**
 * Google Cloud Error Reporting設定
 *
 * エラーを自動的にError Reportingに送信し、集約・分析する
 */

import { ErrorReporting } from '@google-cloud/error-reporting';
import logger from './logger.js';

// Error Reporting クライアントの初期化
export const errorReporting = new ErrorReporting({
  projectId: process.env.GCP_PROJECT_ID || 'kabeuchi-backend',
  reportMode: 'production', // 本番環境でのみ送信
  serviceContext: {
    service: 'kabeuchi-api',
    version: process.env.npm_package_version || '1.0.0',
  },
});

/**
 * エラーをError Reportingに報告する
 *
 * @param {Error} err - エラーオブジェクト
 * @param {object} req - Expressリクエストオブジェクト（オプション）
 */
export function reportError(err, req = null) {
  // ログにエラーを記録
  logger.error('Error occurred', {
    error: err.message,
    stack: err.stack,
    path: req?.path,
    method: req?.method,
    userId: req?.uid,
  });

  // Error Reportingに送信
  if (process.env.NODE_ENV === 'production') {
    errorReporting.report(err, {
      user: req?.uid,
      httpRequest: req
        ? {
            method: req.method,
            url: req.url,
            userAgent: req.headers['user-agent'],
            remoteIp: req.ip,
          }
        : undefined,
    });
  }
}

export default { errorReporting, reportError };