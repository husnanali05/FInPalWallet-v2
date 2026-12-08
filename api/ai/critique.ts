import { routeCritique, type RouterRuntimeOptions } from '../_lib/aiRouter.js';
import {
  guardAiPostRequest,
  sanitizeByok,
  sanitizeCurrency,
  sanitizeLanguage,
} from '../_lib/httpHelpers.js';
import type { RateLimiter } from '../_lib/rateLimiter.js';
import type { ApiRequest, ApiResponse } from '../_lib/types.js';

function toFiniteNonNegative(val: unknown): number | null {
  if (typeof val === 'number' && Number.isFinite(val) && val >= 0) {
    return val;
  }
  return null;
}

export function createCritiqueHandler(
  deps: { limiter?: RateLimiter; runtime?: RouterRuntimeOptions } = {},
) {
  return async function critiqueHandler(req: ApiRequest, res: ApiResponse): Promise<void> {
    const body = guardAiPostRequest(req, res, deps.limiter);
    if (!body) return;

    const topCategory =
      typeof body.topCategory === 'string' && body.topCategory.trim()
        ? body.topCategory.trim().slice(0, 60)
        : 'None';
    const topCategoryAmount = toFiniteNonNegative(body.topCategoryAmount) ?? 0;
    const totalExpenses = toFiniteNonNegative(body.totalExpenses);
    const totalSavings = toFiniteNonNegative(body.totalSavings);
    const savingsTarget = toFiniteNonNegative(body.savingsTarget) ?? 0;
    const daysSinceLastSaving = toFiniteNonNegative(body.daysSinceLastSaving) ?? 0;

    if (totalExpenses === null || totalSavings === null) {
      res.status(400).json({ error: 'Fields "totalExpenses" and "totalSavings" must be non-negative numbers.' });
      return;
    }

    try {
      const result = await routeCritique(
        {
          topCategory,
          topCategoryAmount,
          totalExpenses,
          totalSavings,
          savingsTarget,
          daysSinceLastSaving,
          language: sanitizeLanguage(body.language),
          currency: sanitizeCurrency(body.currency),
          byok: sanitizeByok(body.byok),
        },
        deps.runtime,
      );

      res.status(200).json(result);
    } catch (err) {
      console.error('[api/ai/critique] Unexpected error:', err instanceof Error ? err.message : err);
      res.status(500).json({ error: 'Failed to generate financial insights.' });
    }
  };
}

export default createCritiqueHandler();
