# Node.js 18 ベースイメージ
FROM node:18-slim

# 作業ディレクトリ
WORKDIR /app

# package.json と package-lock.json をコピー
COPY package*.json ./

# 依存関係をインストール
RUN npm ci --omit=dev

# アプリケーションコードをコピー
COPY src/ ./src/

# ポート 8080 を公開（Cloud Run のデフォルト）
EXPOSE 8080

# 環境変数（Cloud Run で上書き可能）
ENV NODE_ENV=production
ENV PORT=8080

# アプリケーションを起動
CMD ["node", "src/server.js"]