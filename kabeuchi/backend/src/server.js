import express from 'express';
import cors from 'cors';
import dotenv from 'dotenv';
import routes from './routes.js';
import logger from './logger.js';
import { reportError } from './error-reporting.js';
import { performanceMiddleware } from './middleware/performance.js';

dotenv.config();

const app = express();
const PORT = process.env.PORT || 8080;

// Middleware
app.use(cors());
app.use(express.json());

// パフォーマンス監視ミドルウェア
app.use(performanceMiddleware);

// Routes
app.use('/', routes);

// 404 handler
app.use((req, res) => {
  res.status(404).json({ error: 'Not Found' });
});

// Error handling middleware
app.use((err, req, res, next) => {
  // Error Reportingに送信
  reportError(err, req);

  res.status(err.status || 500).json({
    error: err.message || 'Internal Server Error',
  });
});

// サーバー起動
app.listen(PORT, () => {
  logger.info('Server started', {
    port: PORT,
    environment: process.env.NODE_ENV || 'development',
    cors: 'enabled',
  });
});

export default app;