/**
 * Secret Manager クライアント
 *
 * GCP Secret Manager からシークレットを取得し、プロセス内キャッシュする
 */

import { SecretManagerServiceClient } from '@google-cloud/secret-manager';

const client = new SecretManagerServiceClient();
const cache = new Map();

/**
 * Secret Manager からシークレットを取得（キャッシュ付き）
 *
 * @param {string} secretName - シークレット名（例: "OPENAI_API_KEY"）
 * @returns {Promise<string>} - シークレットの値
 */
export async function getSecretCached(secretName) {
  // キャッシュ確認
  if (cache.has(secretName)) {
    console.log(`[SECRET] Using cached value for: ${secretName}`);
    return cache.get(secretName);
  }

  const projectId = process.env.GCP_PROJECT || process.env.GOOGLE_CLOUD_PROJECT || 'kabeuchi-backend';
  const name = `projects/${projectId}/secrets/${secretName}/versions/latest`;

  try {
    console.log(`[SECRET] Fetching secret: ${secretName}`);
    const [version] = await client.accessSecretVersion({ name });
    const payload = version.payload?.data?.toString();

    if (!payload) {
      throw new Error(`Secret ${secretName} has no payload`);
    }

    // キャッシュに保存
    cache.set(secretName, payload);
    console.log(`[SECRET] Cached secret: ${secretName}`);

    return payload;
  } catch (error) {
    console.error(`[SECRET] Failed to fetch ${secretName}:`, error.message);
    throw new Error(`Failed to access secret: ${secretName}`);
  }
}

/**
 * キャッシュをクリア（テスト用）
 */
export function clearCache() {
  cache.clear();
  console.log('[SECRET] Cache cleared');
}