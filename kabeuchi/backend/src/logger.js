import winston from 'winston';
import { LoggingWinston } from '@google-cloud/logging-winston';

const { combine, timestamp, errors, json, printf, colorize } = winston.format;

// 開発環境用のフォーマット（読みやすい形式）
const devFormat = printf(({ level, message, timestamp, ...metadata }) => {
  let msg = `${timestamp} [${level}]: ${message}`;
  if (Object.keys(metadata).length > 0) {
    msg += ` ${JSON.stringify(metadata)}`;
  }
  return msg;
});

// 本番環境用のトランスポート
const productionTransports = [
  // Cloud Loggingへ送信（本番環境のみ）
  new LoggingWinston({
    projectId: process.env.GCP_PROJECT_ID,
    logName: 'kabeuchi-api',
  }),
];

// 開発環境用のトランスポート
const developmentTransports = [
  new winston.transports.Console({
    format: combine(colorize(), timestamp(), devFormat),
  }),
];

// 環境に応じてトランスポートを選択
const transports =
  process.env.NODE_ENV === 'production'
    ? productionTransports
    : developmentTransports;

// ロガーの作成
export const logger = winston.createLogger({
  level: process.env.NODE_ENV === 'production' ? 'info' : 'debug',
  format: combine(
    errors({ stack: true }), // エラーのスタックトレースを含める
    timestamp(),
    json() // JSON形式で出力
  ),
  defaultMeta: {
    service: 'kabeuchi-api',
    environment: process.env.NODE_ENV || 'development',
  },
  transports,
});

// 開発環境では常にコンソールにも出力
if (process.env.NODE_ENV !== 'production') {
  logger.add(
    new winston.transports.Console({
      format: combine(colorize(), timestamp(), devFormat),
    })
  );
}

export default logger;