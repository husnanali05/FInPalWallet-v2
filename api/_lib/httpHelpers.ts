import type { RateLimiter } from './rateLimiter.js';
import { defaultAiRateLimiter } from './rateLimiter.js';
import type { ApiRequest, ApiResponse, ByokConfig, ChatHistoryItem } from './types.js';

const MAX_MESSAGE_CHARS = 2000;
const MAX_HISTORY_ITEMS = 8;
const MAX_IMAGE_DATA_URL_BYTES = 4 * 1024 * 1024; // 4 MB base64 cap
const IMAGE_DATA_URI_RE = /^data:image\/(jpeg|jpg|png|webp);base64,[A-Za-z0-9+/=]+$/i;

function readHeader(req: ApiRequest, name: string): string {
  const val = req.headers[name.toLowerCase()] ?? req.headers[name];
  if (Array.isArray(val)) return val[0] || '';
  return val || '';
}

export function getClientIp(req: ApiRequest): string {
  const forwarded = readHeader(req, 'x-forwarded-for');
  if (forwarded) {
    return forwarded.split(',')[0].trim() || 'unknown';
  }
  const realIp = readHeader(req, 'x-real-ip');
  if (realIp) return realIp.trim();
  return req.socket?.remoteAddress || 'unknown';
}

function resolveAllowedOrigin(origin: string): string | null {
  const rawList = (process.env.ALLOWED_ORIGINS || '').trim();
  if (!rawList) {
    if (!origin) return null;
    if (
      origin.startsWith('http://localhost:') ||
      origin.startsWith('http://127.0.0.1:') ||
      origin.endsWith('.vercel.app')
    ) {
      return origin;
    }
    return null;
  }

  const allowed = rawList
    .split(',')
    .map((s) => s.trim())
    .filter(Boolean);
  if (allowed.includes('*')) return origin || '*';
  return allowed.includes(origin) ? origin : null;
}

/**
 * Sets CORS + baseline HTTP security headers and handles OPTIONS preflight.
 * Returns true if the request was already terminated (OPTIONS).
 */
export function applyCorsAndSecurityHeaders(req: ApiRequest, res: ApiResponse): boolean {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('X-Frame-Options', 'DENY');
  res.setHeader('Referrer-Policy', 'strict-origin-when-cross-origin');
  res.setHeader('Vary', 'Origin');

  const origin = readHeader(req, 'origin');
  const allowedOrigin = resolveAllowedOrigin(origin);
  if (allowedOrigin) {
    res.setHeader('Access-Control-Allow-Origin', allowedOrigin);
  }
  res.setHeader('Access-Control-Allow-Methods', 'GET, POST, OPTIONS');
  res.setHeader('Access-Control-Allow-Headers', 'Content-Type, Authorization');

  if (req.method === 'OPTIONS') {
    res.status(204).end();
    return true;
  }
  return false;
}

export function parseRequestBody(req: ApiRequest): Record<string, unknown> {
  if (!req.body) return {};
  if (typeof req.body === 'string') {
    try {
      const parsed = JSON.parse(req.body);
      return parsed && typeof parsed === 'object' ? (parsed as Record<string, unknown>) : {};
    } catch {
      return {};
    }
  }
  if (typeof req.body === 'object' && !Array.isArray(req.body)) {
    return req.body as Record<string, unknown>;
  }
  return {};
}

export function sanitizeToday(raw: unknown): string {
  if (typeof raw === 'string' && /^\d{4}-\d{2}-\d{2}$/.test(raw.trim())) {
    return raw.trim();
  }
  return new Date().toISOString().slice(0, 10);
}

export function sanitizeLanguage(raw: unknown): string {
  return raw === 'en' ? 'en' : 'id';
}

export function sanitizeCurrency(raw: unknown): string {
  return raw === 'USD' ? 'USD' : 'IDR';
}

export function sanitizeHistory(raw: unknown): ChatHistoryItem[] {
  if (!Array.isArray(raw)) return [];
  const items: ChatHistoryItem[] = [];
  for (const entry of raw.slice(-MAX_HISTORY_ITEMS)) {
    if (!entry || typeof entry !== 'object') continue;
    const obj = entry as Record<string, unknown>;
    const role = obj.role === 'assistant' ? 'assistant' : obj.role === 'user' ? 'user' : null;
    const content = typeof obj.content === 'string' ? obj.content.trim().slice(0, 500) : '';
    if (role && content) {
      items.push({ role, content });
    }
  }
  return items;
}

export function validateChatMessage(raw: unknown): { ok: true; value: string } | { ok: false; error: string } {
  if (typeof raw !== 'string') {
    return { ok: false, error: 'Field "message" must be a string.' };
  }
  const trimmed = raw.trim();
  if (!trimmed) {
    return { ok: false, error: 'Field "message" cannot be empty.' };
  }
  if (trimmed.length > MAX_MESSAGE_CHARS) {
    return { ok: false, error: `Field "message" exceeds ${MAX_MESSAGE_CHARS} characters.` };
  }
  return { ok: true, value: trimmed };
}

export function validateImageDataUrl(raw: unknown): { ok: true; value: string } | { ok: false; error: string } {
  if (typeof raw !== 'string' || !raw.trim()) {
    return { ok: false, error: 'Field "imageDataUrl" is required.' };
  }
  const trimmed = raw.trim();
  if (Buffer.byteLength(trimmed, 'utf8') > MAX_IMAGE_DATA_URL_BYTES) {
    return { ok: false, error: 'Receipt image exceeds 4MB limit. Please upload a smaller or compressed photo.' };
  }
  if (!IMAGE_DATA_URI_RE.test(trimmed)) {
    return { ok: false, error: 'Invalid "imageDataUrl" format. Expected base64 jpeg/png/webp data URI.' };
  }
  return { ok: true, value: trimmed };
}

export function sanitizeByok(raw: unknown): ByokConfig | undefined {
  if (!raw || typeof raw !== 'object' || Array.isArray(raw)) return undefined;
  const obj = raw as Record<string, unknown>;
  const provider = obj.provider;
  const apiKey = typeof obj.apiKey === 'string' ? obj.apiKey.trim() : '';
  if ((provider === 'gemini' || provider === 'groq' || provider === 'openrouter') && apiKey.length >= 10) {
    return {
      provider,
      apiKey,
      model: typeof obj.model === 'string' && obj.model.trim() ? obj.model.trim().slice(0, 120) : undefined,
    };
  }
  return undefined;
}

/**
 * Shared guard for POST /api/ai/* handlers: applies CORS/security headers,
 * enforces POST method, checks per-IP rate limit, and returns parsed JSON body.
 * Returns null if the response was already sent.
 */
export function guardAiPostRequest(
  req: ApiRequest,
  res: ApiResponse,
  limiter: RateLimiter = defaultAiRateLimiter,
): Record<string, unknown> | null {
  if (applyCorsAndSecurityHeaders(req, res)) {
    return null;
  }

  if (req.method !== 'POST') {
    res.status(405).json({ error: 'Method not allowed. Use POST.' });
    return null;
  }

  const clientIp = getClientIp(req);
  const limit = limiter.check(clientIp);
  res.setHeader('X-RateLimit-Remaining', String(limit.remaining));

  if (!limit.allowed) {
    res.setHeader('Retry-After', String(limit.resetAfterSec));
    res.status(429).json({
      error: `Too many requests. Please wait ${limit.resetAfterSec}s before trying again.`,
    });
    return null;
  }

  return parseRequestBody(req);
}
