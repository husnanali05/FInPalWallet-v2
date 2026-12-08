import {
  buildLocalCritiqueFallback,
  buildLocalReceiptFallback,
  extractJsonObject,
  normalizeTransactionResponse,
  parseLocalChatFallback,
} from './parsers.js';
import { buildChatSystemPrompt, buildCritiquePrompt, buildReceiptPrompt } from './prompts.js';
import {
  callGeminiProvider,
  callGroqProvider,
  callOpenRouterProvider,
  ProviderError,
  type FetchLike,
} from './providers.js';
import type {
  AiProviderTier,
  ByokConfig,
  ChatRequest,
  CritiqueRequest,
  CritiqueResult,
  ProviderAttempt,
  ReceiptRequest,
  TransactionExtractionResult,
} from './types.js';

export interface RouterRuntimeOptions {
  fetchImpl?: FetchLike;
  env?: Record<string, string | undefined>;
}

interface TierTarget {
  provider: Exclude<AiProviderTier, 'local-fallback'>;
  tier: number;
  apiKey: string;
  model: string;
  timeoutMs: number;
  isByok?: boolean;
}

function buildTierChain(
  isVision: boolean,
  byok: ByokConfig | undefined,
  env: Record<string, string | undefined>,
): TierTarget[] {
  const chain: TierTarget[] = [];

  const defaultModels: Record<Exclude<AiProviderTier, 'local-fallback'>, string> = {
    gemini: env.GEMINI_MODEL || 'gemini-2.5-flash',
    groq: isVision
      ? env.GROQ_VISION_MODEL || 'meta-llama/llama-4-scout-17b-16e-instruct'
      : env.GROQ_MODEL || 'llama-3.3-70b-versatile',
    openrouter: env.OPENROUTER_MODEL || 'openrouter/free',
  };

  if (byok?.apiKey) {
    chain.push({
      provider: byok.provider,
      tier: 0,
      apiKey: byok.apiKey,
      model: byok.model || defaultModels[byok.provider],
      timeoutMs: isVision ? 6500 : 4500,
      isByok: true,
    });
  }

  if (env.GEMINI_API_KEY) {
    chain.push({
      provider: 'gemini',
      tier: 1,
      apiKey: env.GEMINI_API_KEY,
      model: defaultModels.gemini,
      timeoutMs: isVision ? 6500 : 4500,
    });
  }

  if (env.GROQ_API_KEY) {
    chain.push({
      provider: 'groq',
      tier: 2,
      apiKey: env.GROQ_API_KEY,
      model: defaultModels.groq,
      timeoutMs: isVision ? 5000 : 3500,
    });
  }

  if (env.OPENROUTER_API_KEY) {
    chain.push({
      provider: 'openrouter',
      tier: 3,
      apiKey: env.OPENROUTER_API_KEY,
      model: defaultModels.openrouter,
      timeoutMs: isVision ? 5000 : 3500,
    });
  }

  return chain;
}

async function invokeTier(
  target: TierTarget,
  params: {
    systemPrompt: string;
    userText: string;
    history?: ChatRequest['history'];
    imageDataUrl?: string;
    fetchImpl?: FetchLike;
  },
): Promise<string> {
  const common = {
    apiKey: target.apiKey,
    model: target.model,
    systemPrompt: params.systemPrompt,
    userText: params.userText,
    history: params.history,
    imageDataUrl: params.imageDataUrl,
    timeoutMs: target.timeoutMs,
    fetchImpl: params.fetchImpl,
  };

  switch (target.provider) {
    case 'gemini':
      return callGeminiProvider(common);
    case 'groq':
      return callGroqProvider(common);
    case 'openrouter':
      return callOpenRouterProvider(common);
  }
}

/**
 * 4-Tier Resilient AI Router for Chat & Text Transaction Extraction.
 */
export async function routeChat(
  req: ChatRequest,
  runtime: RouterRuntimeOptions = {},
): Promise<TransactionExtractionResult> {
  const env = runtime.env ?? process.env;
  const today = req.today || new Date().toISOString().slice(0, 10);
  const language = req.language || 'id';
  const currency = req.currency || 'IDR';
  const systemPrompt = buildChatSystemPrompt(today, language, currency);

  const chain = buildTierChain(false, req.byok, env);
  const attempts: ProviderAttempt[] = [];

  for (let i = 0; i < chain.length; i++) {
    const target = chain[i];
    try {
      const rawText = await invokeTier(target, {
        systemPrompt,
        userText: req.message,
        history: req.history,
        fetchImpl: runtime.fetchImpl,
      });

      const parsed = extractJsonObject(rawText);
      if (!parsed) {
        attempts.push({
          provider: target.isByok ? `${target.provider}-byok` : target.provider,
          tier: target.tier,
          status: 422,
          reason: 'Invalid JSON response from model',
        });
        continue;
      }

      const normalized = normalizeTransactionResponse(parsed, today, false);
      return {
        ...normalized,
        meta: {
          provider: target.provider,
          tier: target.tier,
          model: target.model,
          fallbackUsed: i > 0 || attempts.length > 0,
          attempts,
        },
      };
    } catch (err) {
      const status = err instanceof ProviderError ? err.status : 500;
      const reason = err instanceof Error ? err.message : 'Unknown error';
      attempts.push({
        provider: target.isByok ? `${target.provider}-byok` : target.provider,
        tier: target.tier,
        status,
        reason,
      });
    }
  }

  // Tier 4: Deterministic Offline / Zero-Quota Regex Fallback
  const fallback = parseLocalChatFallback(req.message, today, language);
  return {
    ...fallback,
    meta: {
      provider: 'local-fallback',
      tier: 4,
      model: 'deterministic-regex-parser-v1',
      fallbackUsed: true,
      attempts,
    },
  };
}

/**
 * 4-Tier Resilient AI Router for Receipt Image Vision OCR.
 */
export async function routeReceipt(
  req: ReceiptRequest,
  runtime: RouterRuntimeOptions = {},
): Promise<TransactionExtractionResult> {
  const env = runtime.env ?? process.env;
  const today = req.today || new Date().toISOString().slice(0, 10);
  const language = req.language || 'id';
  const currency = req.currency || 'IDR';
  const prompt = buildReceiptPrompt(today, req.message || '', language, currency);

  const chain = buildTierChain(true, req.byok, env);
  const attempts: ProviderAttempt[] = [];

  for (let i = 0; i < chain.length; i++) {
    const target = chain[i];
    try {
      const rawText = await invokeTier(target, {
        systemPrompt: prompt,
        userText: prompt,
        imageDataUrl: req.imageDataUrl,
        fetchImpl: runtime.fetchImpl,
      });

      const parsed = extractJsonObject(rawText);
      if (!parsed) {
        attempts.push({
          provider: target.isByok ? `${target.provider}-byok` : target.provider,
          tier: target.tier,
          status: 422,
          reason: 'Invalid JSON response from vision model',
        });
        continue;
      }

      const normalized = normalizeTransactionResponse(parsed, today, true);
      return {
        ...normalized,
        meta: {
          provider: target.provider,
          tier: target.tier,
          model: target.model,
          fallbackUsed: i > 0 || attempts.length > 0,
          attempts,
        },
      };
    } catch (err) {
      const status = err instanceof ProviderError ? err.status : 500;
      const reason = err instanceof Error ? err.message : 'Unknown error';
      attempts.push({
        provider: target.isByok ? `${target.provider}-byok` : target.provider,
        tier: target.tier,
        status,
        reason,
      });
    }
  }

  const fallback = buildLocalReceiptFallback(today, language);
  return {
    ...fallback,
    meta: {
      provider: 'local-fallback',
      tier: 4,
      model: 'receipt-manual-fallback-v1',
      fallbackUsed: true,
      attempts,
    },
  };
}

/**
 * 4-Tier Resilient AI Router for Friendly Financial Insights.
 */
export async function routeCritique(
  req: CritiqueRequest,
  runtime: RouterRuntimeOptions = {},
): Promise<CritiqueResult> {
  const env = runtime.env ?? process.env;
  const { systemPrompt, userPrompt } = buildCritiquePrompt(req);

  const chain = buildTierChain(false, req.byok, env);
  const attempts: ProviderAttempt[] = [];

  for (let i = 0; i < chain.length; i++) {
    const target = chain[i];
    try {
      const rawText = await invokeTier(target, {
        systemPrompt,
        userText: userPrompt,
        fetchImpl: runtime.fetchImpl,
      });

      const parsed = extractJsonObject(rawText);
      const list = parsed?.critiques;
      if (!Array.isArray(list) || list.length === 0) {
        attempts.push({
          provider: target.isByok ? `${target.provider}-byok` : target.provider,
          tier: target.tier,
          status: 422,
          reason: 'Missing critiques array in model JSON',
        });
        continue;
      }

      const critiques = list
        .map((x) => String(x).trim())
        .filter(Boolean)
        .slice(0, 3);

      if (critiques.length === 0) {
        continue;
      }

      return {
        critiques,
        meta: {
          provider: target.provider,
          tier: target.tier,
          model: target.model,
          fallbackUsed: i > 0 || attempts.length > 0,
          attempts,
        },
      };
    } catch (err) {
      const status = err instanceof ProviderError ? err.status : 500;
      const reason = err instanceof Error ? err.message : 'Unknown error';
      attempts.push({
        provider: target.isByok ? `${target.provider}-byok` : target.provider,
        tier: target.tier,
        status,
        reason,
      });
    }
  }

  return {
    critiques: buildLocalCritiqueFallback(req),
    meta: {
      provider: 'local-fallback',
      tier: 4,
      model: 'deterministic-insights-v1',
      fallbackUsed: true,
      attempts,
    },
  };
}
