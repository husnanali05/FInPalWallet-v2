import type { ChatHistoryItem, GeminiContent, GeminiPart, OpenAiMessage } from './types.js';

export type FetchLike = typeof fetch;

export class ProviderError extends Error {
  readonly status: number;
  readonly provider: string;

  constructor(status: number, provider: string, message: string) {
    super(message);
    this.name = 'ProviderError';
    this.status = status;
    this.provider = provider;
  }
}

export interface ProviderCallOptions {
  apiKey: string;
  model: string;
  systemPrompt: string;
  userText: string;
  history?: ChatHistoryItem[];
  imageDataUrl?: string;
  timeoutMs: number;
  fetchImpl?: FetchLike;
}

function parseBase64DataUrl(dataUrl: string): { mimeType: string; data: string } | null {
  const match = /^data:(image\/(?:jpeg|jpg|png|webp));base64,(.+)$/i.exec(dataUrl.trim());

  if (!match) return null;

  return {
    mimeType: match[1].toLowerCase() === 'image/jpg' ? 'image/jpeg' : match[1].toLowerCase(),
    data: match[2],
  };
}

async function fetchWithTimeout(
  url: string,
  init: RequestInit,
  timeoutMs: number,
  provider: string,
  fetchImpl: FetchLike,
): Promise<Response> {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), timeoutMs);

  try {
    return await fetchImpl(url, { ...init, signal: controller.signal });
  } catch (err) {
    const isAbort = err instanceof Error && err.name === 'AbortError';
    throw new ProviderError(
      isAbort ? 504 : 502,
      provider,
      isAbort ? `Timeout after ${timeoutMs}ms` : err instanceof Error ? err.message : 'Network error',
    );
  } finally {
    clearTimeout(timer);
  }
}

/**
 * Tier 1: Google Gemini REST API (Text + Vision OCR + JSON output).
 */
export async function callGeminiProvider(opts: ProviderCallOptions): Promise<string> {
  const fetchImpl = opts.fetchImpl ?? fetch;
  const endpoint = `https://generativelanguage.googleapis.com/v1beta/models/${encodeURIComponent(opts.model)}:generateContent?key=${encodeURIComponent(opts.apiKey)}`;

  const contents: GeminiContent[] = [];

  for (const h of opts.history || []) {
    contents.push({
      role: h.role === 'assistant' ? 'model' : 'user',
      parts: [{ text: h.content }],
    });
  }

  const userParts: GeminiPart[] = [{ text: opts.userText }];

  if (opts.imageDataUrl) {
    const parsedImg = parseBase64DataUrl(opts.imageDataUrl);

    if (parsedImg) {
      userParts.unshift({
        inlineData: {
          mimeType: parsedImg.mimeType,
          data: parsedImg.data,
        },
      });
    }
  }

  contents.push({ role: 'user', parts: userParts });

  const body = {
    systemInstruction: {
      parts: [{ text: opts.systemPrompt }],
    },
    contents,
    generationConfig: {
      temperature: 0.25,
      maxOutputTokens: 600,
      responseMimeType: 'application/json',
    },
  };

  const res = await fetchWithTimeout(
    endpoint,
    {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify(body),
    },
    opts.timeoutMs,
    'gemini',
    fetchImpl,
  );

  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new ProviderError(res.status, 'gemini', errText.slice(0, 200) || `HTTP ${res.status}`);
  }

  // SAFETY: HTTP 2xx Gemini API JSON matches GenerateContentResponse schema; fields checked via optional chaining.
  const data = (await res.json()) as {
    candidates?: Array<{ content?: { parts?: Array<{ text?: string }> } }>;
  };

  const text = data.candidates?.[0]?.content?.parts?.[0]?.text || '';

  if (!text.trim()) {
    throw new ProviderError(502, 'gemini', 'Empty response from Gemini');
  }

  return text;
}

/**
 * Tier 2: Groq OpenAI-Compatible API (Fast text + vision backup).
 */
export async function callGroqProvider(opts: ProviderCallOptions): Promise<string> {
  const fetchImpl = opts.fetchImpl ?? fetch;

  const messages: OpenAiMessage[] = [
    { role: 'system', content: opts.systemPrompt },
    ...(opts.history || []).map((h) => ({ role: h.role, content: h.content })),
  ];

  if (opts.imageDataUrl) {
    messages.push({
      role: 'user',
      content: [
        { type: 'image_url', image_url: { url: opts.imageDataUrl } },
        { type: 'text', text: opts.userText },
      ],
    });
  } else {
    messages.push({ role: 'user', content: opts.userText });
  }

  const res = await fetchWithTimeout(
    'https://api.groq.com/openai/v1/chat/completions',
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${opts.apiKey}`,
      },
      body: JSON.stringify({
        model: opts.model,
        messages,
        max_tokens: 550,
        temperature: 0.25,
      }),
    },
    opts.timeoutMs,
    'groq',
    fetchImpl,
  );

  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new ProviderError(res.status, 'groq', errText.slice(0, 200) || `HTTP ${res.status}`);
  }

  // SAFETY: HTTP 2xx OpenAI-compatible API JSON matches ChatCompletion schema; fields checked via optional chaining.
  const data = (await res.json()) as {
    choices?: Array<{ message?: { content?: string } }>;
  };

  const text = data.choices?.[0]?.message?.content || '';

  if (!text.trim()) {
    throw new ProviderError(502, 'groq', 'Empty response from Groq');
  }

  return text;
}

/**
 * Tier 3: OpenRouter Free Models API (Optional third backup tier).
 */
export async function callOpenRouterProvider(opts: ProviderCallOptions): Promise<string> {
  const fetchImpl = opts.fetchImpl ?? fetch;

  const messages: OpenAiMessage[] = [
    { role: 'system', content: opts.systemPrompt },
    ...(opts.history || []).map((h) => ({ role: h.role, content: h.content })),
  ];

  if (opts.imageDataUrl) {
    messages.push({
      role: 'user',
      content: [
        { type: 'image_url', image_url: { url: opts.imageDataUrl } },
        { type: 'text', text: opts.userText },
      ],
    });
  } else {
    messages.push({ role: 'user', content: opts.userText });
  }

  const res = await fetchWithTimeout(
    'https://openrouter.ai/api/v1/chat/completions',
    {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        Authorization: `Bearer ${opts.apiKey}`,
        'HTTP-Referer': process.env.APP_URL || 'https://finpal-wallet-v2.vercel.app',
        'X-Title': 'FinPal Wallet v2',
      },
      body: JSON.stringify({
        model: opts.model,
        messages,
        max_tokens: 550,
        temperature: 0.25,
      }),
    },
    opts.timeoutMs,
    'openrouter',
    fetchImpl,
  );

  if (!res.ok) {
    const errText = await res.text().catch(() => '');
    throw new ProviderError(res.status, 'openrouter', errText.slice(0, 200) || `HTTP ${res.status}`);
  }

  // SAFETY: HTTP 2xx OpenAI-compatible API JSON matches ChatCompletion schema; fields checked via optional chaining.
  const data = (await res.json()) as {
    choices?: Array<{ message?: { content?: string } }>;
  };

  const text = data.choices?.[0]?.message?.content || '';

  if (!text.trim()) {
    throw new ProviderError(502, 'openrouter', 'Empty response from OpenRouter');
  }

  return text;
}
