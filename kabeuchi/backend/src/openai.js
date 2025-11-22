/**
 * OpenAI API 呼び出し（本実装）
 *
 * Secret Manager から APIキーを取得し、gpt-4o-mini で短文コーチング＆要約を生成
 */

import axios from 'axios';
import { getSecretCached } from './secrets.js';

const OPENAI_API_URL = 'https://api.openai.com/v1/chat/completions';
const MODEL = 'gpt-4o-mini';

/**
 * AIコーチの短文応答を生成（30文字以内）
 *
 * @param {string} userText - ユーザーの入力テキスト
 * @param {string} conversationHistory - 会話履歴（オプション）
 * @returns {Promise<string>} - AIコーチの応答（30文字以内）
 */
export async function generateCoachComment(userText, conversationHistory) {
  try {
    // Secret Manager から OpenAI APIキーを取得
    const apiKey = await getSecretCached('OPENAI_API_KEY');

    // システムプロンプト（30文字以内の制約）
    const systemPrompt = `あなたは優秀なビジネスに関する相談を受けるコーチングのプロです。壁打ちの相手として、ユーザーの考えを深めるための短い質問やコメントをしてください。

ルール：
- 基本的にはコーチングを行い、できる限りティーチングは行わない。
- 30文字以内で応答する
- 1つの質問を基本的には行う。ただし、コメントの内容がまとまっていないようであれば、コメントをし理解の確認や整理をしてあげる。
- こうしろというアドバイスではなく、質問をすることにより思考を促進する内容にする。
- 具体例や詳細を求める質問が効果的
- 以下に記載している「これまでの会話」を踏まえて応答する

これまでの会話：
${conversationHistory || '(まだ会話履歴はありません)'}`;

    const messages = [
      { role: 'system', content: systemPrompt },
      { role: 'user', content: userText },
    ];

    console.log('[OPENAI] Calling API for short coach comment');
    const response = await axios.post(
      OPENAI_API_URL,
      {
        model: MODEL,
        messages,
        max_tokens: 100,
        temperature: 0.7,
      },
      {
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${apiKey}`,
        },
        timeout: 30000, // 30秒タイムアウト
      }
    );

    const reply = response.data.choices?.[0]?.message?.content?.trim();
    if (!reply) {
      throw new Error('No content in OpenAI response');
    }

    console.log('[OPENAI] Success:', reply.substring(0, 50));
    return reply;
  } catch (error) {
    console.error('[OPENAI] Error:', error.message);

    // フォールバック: エラー時は固定返信
    const fallbackReplies = [
      'もう少し詳しく教えてください。',
      'それについてどう考えていますか?',
      '具体的にはどういうことでしょう?',
    ];
    return fallbackReplies[Math.floor(Math.random() * fallbackReplies.length)];
  }
}

/**
 * 長文要約を生成
 *
 * @param {string} conversationText - 会話全文
 * @returns {Promise<string>} - 構造化された要約
 */
export async function generateSummary(conversationText) {
  try {
    const apiKey = await getSecretCached('OPENAI_API_KEY');

    const systemPrompt = `これまでの壁打ち対話を分析し、思考プロセスの全体像をまとめてください。

以下の形式で長文の要約を作成してください：

# 🗒️ 20文字程度の簡潔な要約

# 🎯 主要な論点・気づき
## 論点1: [タイトル]
- 内容の詳細
- 関連する根拠や背景

## 論点2: [タイトル]
- 内容の詳細
- 関連する根拠や背景

# 🔍 論理的分析
- **思考の流れ**: どのように思考が発展したか
- **論理構造**: 議論のMECE性、因果関係の妥当性
- **前提条件**: 暗黙の前提や仮定の妥当性
- **根拠の強度**: 提示された根拠の信頼性（強/中/弱）

# ⚡ 重要な気づき・洞察
- このセッションで得られた最も重要な洞察
- 思考の転換点や新しい視点

# 🚧 今後の課題・検討事項
1. さらに深掘りが必要な点
2. 検証すべき仮説
3. 収集すべき情報・データ

# 📋 次のアクション
1. 具体的に取り組むべき事項
2. 意思決定に必要な選択肢の整理
3. タイムラインの検討

# 💡 推奨フレームワーク・参考書籍
- この問題に適用できる思考フレームワーク
- おすすめの書籍（タイトル、著者、推奨理由）`;

    const messages = [
      { role: 'system', content: systemPrompt },
      { role: 'user', content: `${conversationText}\n\n■これまでのやり取り` },
    ];

    console.log('[OPENAI] Calling API for summary');
    const response = await axios.post(
      OPENAI_API_URL,
      {
        model: MODEL,
        messages,
        max_tokens: 1500,
        temperature: 0.3,
      },
      {
        headers: {
          'Content-Type': 'application/json',
          Authorization: `Bearer ${apiKey}`,
        },
        timeout: 60000, // 60秒タイムアウト
      }
    );

    const summary = response.data.choices?.[0]?.message?.content?.trim();
    if (!summary) {
      throw new Error('No content in OpenAI response');
    }

    console.log('[OPENAI] Summary generated successfully');
    return summary;
  } catch (error) {
    console.error('[OPENAI] Summary error:', error.message);
    throw new Error('Failed to generate summary');
  }
}