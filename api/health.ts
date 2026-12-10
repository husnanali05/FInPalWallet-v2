import { applyCorsAndSecurityHeaders } from './_lib/httpHelpers.js';
import type { ApiRequest, ApiResponse } from './_lib/types.js';

export default function handler(req: ApiRequest, res: ApiResponse): void {
  if (applyCorsAndSecurityHeaders(req, res)) {
    return;
  }

  if (req.method !== 'GET') {
    res.status(405).json({ error: 'Method not allowed. Use GET.' });

    return;
  }

  res.status(200).json({
    status: 'ok',
    service: 'finpal-wallet-v2',
    version: '2.0.0-dev',
    timestamp: new Date().toISOString(),
    providersConfigured: {
      gemini: Boolean(process.env.GEMINI_API_KEY),
      groq: Boolean(process.env.GROQ_API_KEY),
      openrouter: Boolean(process.env.OPENROUTER_API_KEY),
      localFallback: true,
    },
  });
}
