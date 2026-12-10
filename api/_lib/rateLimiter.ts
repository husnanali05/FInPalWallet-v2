export interface RateLimitConfig {
  maxRequests: number;
  windowMs: number;
}

export interface RateLimitResult {
  allowed: boolean;
  remaining: number;
  resetAfterSec: number;
}

export interface RateLimiter {
  check: (key: string, nowMs?: number) => RateLimitResult;
  reset: () => void;
}

/**
 * Creates a bounded sliding-window in-memory rate limiter keyed by client IP.
 */
export function createRateLimiter(config?: Partial<RateLimitConfig>): RateLimiter {
  const maxRequests = config?.maxRequests ?? (Number(process.env.RATE_LIMIT_MAX) || 20);
  const windowMs = config?.windowMs ?? (Number(process.env.RATE_LIMIT_WINDOW_MS) || 60_000);
  const hits = new Map<string, number[]>();

  function pruneStale(nowMs: number): void {
    if (hits.size < 500) return;
    const cutoff = nowMs - windowMs;

    for (const [k, timestamps] of hits.entries()) {
      const fresh = timestamps.filter((ts) => ts > cutoff);

      if (fresh.length === 0) {
        hits.delete(k);
      } else {
        hits.set(k, fresh);
      }
    }
  }

  return {
    check(key: string, nowMs = Date.now()): RateLimitResult {
      pruneStale(nowMs);
      const cutoff = nowMs - windowMs;
      const existing = (hits.get(key) || []).filter((ts) => ts > cutoff);

      if (existing.length >= maxRequests) {
        hits.set(key, existing);
        const oldest = existing[0] ?? nowMs;
        const resetAfterSec = Math.max(1, Math.ceil((oldest + windowMs - nowMs) / 1000));

        return {
          allowed: false,
          remaining: 0,
          resetAfterSec,
        };
      }

      existing.push(nowMs);
      hits.set(key, existing);

      return {
        allowed: true,
        remaining: Math.max(0, maxRequests - existing.length),
        resetAfterSec: Math.ceil(windowMs / 1000),
      };
    },

    reset(): void {
      hits.clear();
    },
  };
}

export const defaultAiRateLimiter = createRateLimiter();
