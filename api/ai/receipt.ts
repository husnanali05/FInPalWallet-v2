import { routeReceipt, type RouterRuntimeOptions } from '../_lib/aiRouter.js';
import {
  guardAiPostRequest,
  sanitizeByok,
  sanitizeCurrency,
  sanitizeLanguage,
  sanitizeToday,
  validateImageDataUrl,
} from '../_lib/httpHelpers.js';
import { readTrimmedString } from '../_lib/typeGuards.js';
import type { RateLimiter } from '../_lib/rateLimiter.js';
import type { ApiRequest, ApiResponse } from '../_lib/types.js';

export function createReceiptHandler(
  deps: { limiter?: RateLimiter; runtime?: RouterRuntimeOptions } = {},
) {
  return async function receiptHandler(req: ApiRequest, res: ApiResponse): Promise<void> {
    const body = guardAiPostRequest(req, res, deps.limiter);

    if (!body) return;

    const imgCheck = validateImageDataUrl(body.imageDataUrl);

    if (!imgCheck.ok) {
      res.status(400).json({ error: imgCheck.error });

      return;
    }

    const message = readTrimmedString(body.message, 500);

    try {
      const result = await routeReceipt(
        {
          message,
          imageDataUrl: imgCheck.value,
          today: sanitizeToday(body.today),
          language: sanitizeLanguage(body.language),
          currency: sanitizeCurrency(body.currency),
          byok: sanitizeByok(body.byok),
        },
        deps.runtime,
      );

      res.status(200).json(result);
    } catch (err) {
      console.error('[api/ai/receipt] Unexpected error:', err instanceof Error ? err.message : err);
      res.status(500).json({ error: 'Failed to process receipt image.' });
    }
  };
}

export default createReceiptHandler();
