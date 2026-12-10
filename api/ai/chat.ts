import { routeChat, type RouterRuntimeOptions } from '../_lib/aiRouter.js';
import {
  guardAiPostRequest,
  sanitizeByok,
  sanitizeCurrency,
  sanitizeHistory,
  sanitizeLanguage,
  sanitizeToday,
  validateChatMessage,
} from '../_lib/httpHelpers.js';
import type { RateLimiter } from '../_lib/rateLimiter.js';
import type { ApiRequest, ApiResponse } from '../_lib/types.js';

export function createChatHandler(
  deps: { limiter?: RateLimiter; runtime?: RouterRuntimeOptions } = {},
) {
  return async function chatHandler(req: ApiRequest, res: ApiResponse): Promise<void> {
    const body = guardAiPostRequest(req, res, deps.limiter);

    if (!body) return;

    const msgCheck = validateChatMessage(body.message);

    if (!msgCheck.ok) {
      res.status(400).json({ error: msgCheck.error });

      return;
    }

    try {
      const result = await routeChat(
        {
          message: msgCheck.value,
          history: sanitizeHistory(body.history),
          today: sanitizeToday(body.today),
          language: sanitizeLanguage(body.language),
          currency: sanitizeCurrency(body.currency),
          byok: sanitizeByok(body.byok),
        },
        deps.runtime,
      );

      res.status(200).json(result);
    } catch (err) {
      console.error('[api/ai/chat] Unexpected error:', err instanceof Error ? err.message : err);
      res.status(500).json({ error: 'Failed to process AI chat request.' });
    }
  };
}

export default createChatHandler();
