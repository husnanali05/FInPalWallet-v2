import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import test from 'node:test';
import { createRateLimiter } from '../../api/_lib/rateLimiter';
import type { ApiJsonPayload, ApiRequest, ApiResponse, JsonObject } from '../../api/_lib/types';
import { createChatHandler } from '../../api/ai/chat';
import { createCritiqueHandler } from '../../api/ai/critique';
import { createReceiptHandler } from '../../api/ai/receipt';
import configHandler from '../../api/config';
import healthHandler from '../../api/health';

function createMockRes() {
  let statusCode = 200;
  let jsonBody: ApiJsonPayload = null;
  let ended = false;
  const headers: Record<string, string> = {};

  const res: ApiResponse = {
    status(code: number) {
      statusCode = code;

      return res;
    },
    json(body: ApiJsonPayload) {
      jsonBody = body;
      ended = true;
    },
    setHeader(name: string, value: string) {
      headers[name.toLowerCase()] = value;
    },
    end() {
      ended = true;
    },
  };

  return {
    res,
    getStatus: () => statusCode,
    // SAFETY: Mock handlers only serialize JSON object payloads in these handler tests.
    getJson: () => jsonBody as JsonObject,
    getHeaders: () => headers,
    isEnded: () => ended,
  };
}

test('GET /api/health returns 200 OK without leaking API secrets', () => {
  const prevGem = process.env.GEMINI_API_KEY;
  process.env.GEMINI_API_KEY = 'super-secret-value-should-never-appear';

  try {
    const req: ApiRequest = { method: 'GET', headers: {} };
    const mock = createMockRes();
    healthHandler(req, mock.res);

    assert.equal(mock.getStatus(), 200);
    const body = mock.getJson();
    assert.equal(body.status, 'ok');
    assert.equal(JSON.stringify(body).includes('super-secret-value'), false);
    assert.deepEqual(body.providersConfigured, {
      gemini: true,
      groq: Boolean(process.env.GROQ_API_KEY),
      openrouter: Boolean(process.env.OPENROUTER_API_KEY),
      localFallback: true,
    });
  } finally {
    if (prevGem === undefined) {
      delete process.env.GEMINI_API_KEY;
    } else {
      process.env.GEMINI_API_KEY = prevGem;
    }
  }
});

test('OPTIONS preflight returns 204 with CORS headers', async () => {
  const handler = createChatHandler();

  const req: ApiRequest = {
    method: 'OPTIONS',
    headers: { origin: 'http://localhost:3000' },
  };

  const mock = createMockRes();
  await handler(req, mock.res);

  assert.equal(mock.getStatus(), 204);
  assert.equal(mock.getHeaders()['access-control-allow-origin'], 'http://localhost:3000');
  assert.equal(mock.isEnded(), true);
});

test('POST /api/ai/chat validates input, runs Tier 4 fallback, and enforces rate limits', async () => {
  const limiter = createRateLimiter({ maxRequests: 2, windowMs: 60_000 });
  const handler = createChatHandler({ limiter, runtime: { env: {} } });

  // Empty message -> 400
  const badMock = createMockRes();
  await handler({ method: 'POST', headers: {}, body: { message: '   ' } }, badMock.res);
  assert.equal(badMock.getStatus(), 400);

  // Overlong message -> 400
  const longMock = createMockRes();
  await handler({ method: 'POST', headers: {}, body: { message: 'x'.repeat(2100) } }, longMock.res);
  assert.equal(longMock.getStatus(), 400);

  // Valid request 3 (Wait: limiter checked all POST requests, so test rate limit cleanly with fresh limiter)
  const freshLimiter = createRateLimiter({ maxRequests: 2, windowMs: 60_000 });
  const rateHandler = createChatHandler({ limiter: freshLimiter, runtime: { env: {} } });

  const ok1 = createMockRes();
  await rateHandler(
    { method: 'POST', headers: { 'x-forwarded-for': '9.9.9.9' }, body: { message: 'jajan boba 25k' } },
    ok1.res,
  );
  assert.equal(ok1.getStatus(), 200);
  assert.equal(ok1.getJson().amount, 25000);
  assert.equal(ok1.getJson().category, 'Food');

  const ok2 = createMockRes();
  await rateHandler(
    { method: 'POST', headers: { 'x-forwarded-for': '9.9.9.9' }, body: { message: 'halo' } },
    ok2.res,
  );
  assert.equal(ok2.getStatus(), 200);

  const blocked = createMockRes();
  await rateHandler(
    { method: 'POST', headers: { 'x-forwarded-for': '9.9.9.9' }, body: { message: 'kopi 20k' } },
    blocked.res,
  );
  assert.equal(blocked.getStatus(), 429);
});

test('POST /api/ai/receipt validates imageDataUrl and falls back cleanly', async () => {
  const limiter = createRateLimiter({ maxRequests: 10, windowMs: 60_000 });
  const handler = createReceiptHandler({ limiter, runtime: { env: {} } });

  const badMock = createMockRes();
  await handler({ method: 'POST', headers: {}, body: { imageDataUrl: 'https://evil.com/x.png' } }, badMock.res);
  assert.equal(badMock.getStatus(), 400);

  const okMock = createMockRes();
  await handler(
    {
      method: 'POST',
      headers: {},
      body: { imageDataUrl: 'data:image/png;base64,iVBORw0KGgo=' },
    },
    okMock.res,
  );
  assert.equal(okMock.getStatus(), 200);
  assert.equal(okMock.getJson().amount, 0);
  assert.equal(okMock.getJson().description, 'Scan Struk / Receipt');
});

test('POST /api/ai/critique validates numeric fields and returns 3 critiques', async () => {
  const limiter = createRateLimiter({ maxRequests: 10, windowMs: 60_000 });
  const handler = createCritiqueHandler({ limiter, runtime: { env: {} } });

  const badMock = createMockRes();
  await handler(
    { method: 'POST', headers: {}, body: { totalExpenses: -10, totalSavings: 100 } },
    badMock.res,
  );
  assert.equal(badMock.getStatus(), 400);

  const okMock = createMockRes();
  await handler(
    {
      method: 'POST',
      headers: {},
      body: {
        topCategory: 'Food',
        topCategoryAmount: 200000,
        totalExpenses: 350000,
        totalSavings: 500000,
        savingsTarget: 1500000,
        daysSinceLastSaving: 3,
      },
    },
    okMock.res,
  );
  assert.equal(okMock.getStatus(), 200);
  const critiques = okMock.getJson().critiques;
  assert.ok(Array.isArray(critiques));
  assert.equal(critiques.length, 3);
});

test('GET /api/config returns Supabase client status without leaking service or AI secrets', () => {
  const prevUrl = process.env.SUPABASE_URL;
  const prevAnon = process.env.SUPABASE_ANON_KEY;
  const prevService = process.env.SUPABASE_SERVICE_ROLE_KEY;
  const prevGem = process.env.GEMINI_API_KEY;

  process.env.SUPABASE_URL = 'https://demo.supabase.co/';
  process.env.SUPABASE_ANON_KEY = 'anon-public-key-123';
  process.env.SUPABASE_SERVICE_ROLE_KEY = 'super-secret-service-role';
  process.env.GEMINI_API_KEY = 'super-secret-gemini';

  try {
    const mockEnabled = createMockRes();
    configHandler({ method: 'GET', headers: {} }, mockEnabled.res);
    assert.equal(mockEnabled.getStatus(), 200);
    const body = mockEnabled.getJson();
    assert.equal(body.cloudSyncEnabled, true);
    assert.equal(body.supabaseUrl, 'https://demo.supabase.co');
    assert.equal(body.supabaseAnonKey, 'anon-public-key-123');
    assert.equal(JSON.stringify(body).includes('super-secret-service-role'), false);
    assert.equal(JSON.stringify(body).includes('super-secret-gemini'), false);

    delete process.env.SUPABASE_URL;
    delete process.env.SUPABASE_ANON_KEY;
    const mockDisabled = createMockRes();
    configHandler({ method: 'GET', headers: {} }, mockDisabled.res);
    assert.equal(mockDisabled.getStatus(), 200);
    assert.equal(mockDisabled.getJson().cloudSyncEnabled, false);
    assert.equal(mockDisabled.getJson().supabaseUrl, '');

    const mockMethod = createMockRes();
    configHandler({ method: 'POST', headers: {} }, mockMethod.res);
    assert.equal(mockMethod.getStatus(), 405);
  } finally {
    if (prevUrl === undefined) delete process.env.SUPABASE_URL;
    else process.env.SUPABASE_URL = prevUrl;

    if (prevAnon === undefined) delete process.env.SUPABASE_ANON_KEY;
    else process.env.SUPABASE_ANON_KEY = prevAnon;

    if (prevService === undefined) delete process.env.SUPABASE_SERVICE_ROLE_KEY;
    else process.env.SUPABASE_SERVICE_ROLE_KEY = prevService;

    if (prevGem === undefined) delete process.env.GEMINI_API_KEY;
    else process.env.GEMINI_API_KEY = prevGem;
  }
});

test('all relative imports inside api/**/*.ts include explicit .js ESM extensions (ERR-018)', () => {
  const apiDir = path.resolve(process.cwd(), 'api');
  const tsFiles: string[] = [];

  function walk(dir: string) {
    for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
      const fullPath = path.join(dir, entry.name);

      if (entry.isDirectory()) {
        walk(fullPath);
      } else if (entry.name.endsWith('.ts')) {
        tsFiles.push(fullPath);
      }
    }
  }

  walk(apiDir);
  assert.ok(tsFiles.length >= 10);

  const relativeImportRe = /\bfrom\s+['"](\.[^'"]+)['"]/g;
  const missingExt: string[] = [];

  for (const file of tsFiles) {
    const src = fs.readFileSync(file, 'utf8');
    let match: RegExpExecArray | null;

    while ((match = relativeImportRe.exec(src)) !== null) {
      const spec = match[1];

      if (!spec.endsWith('.js') && !spec.endsWith('.json')) {
        missingExt.push(`${path.relative(process.cwd(), file)} -> ${spec}`);
      }
    }
  }

  assert.deepEqual(missingExt, []);
});
