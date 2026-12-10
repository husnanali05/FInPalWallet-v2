import assert from 'node:assert/strict';
import test from 'node:test';
import { routeChat, routeCritique, routeReceipt } from '../../api/_lib/aiRouter';
import type { ApiJsonPayload } from '../../api/_lib/types';

function jsonResponse(body: ApiJsonPayload, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { 'Content-Type': 'application/json' },
  });
}

test('routeChat uses Tier 1 Gemini when healthy', async () => {
  const mockFetch: typeof fetch = async (input) => {
    const url = String(input);
    assert.ok(url.includes('generativelanguage.googleapis.com'));

    return jsonResponse({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  date: '2026-12-05',
                  category: 'Food',
                  amount: 75000,
                  description: 'Sate Ayam',
                  type: 'expense',
                  slangExplanation: 'Sate hits different!',
                  reply: 'Sate 75k dicatat!',
                }),
              },
            ],
          },
        },
      ],
    });
  };

  const res = await routeChat(
    { message: 'jajan sate 75k', today: '2026-12-05' },
    {
      fetchImpl: mockFetch,
      env: { GEMINI_API_KEY: 'gem-key', GROQ_API_KEY: 'groq-key', OPENROUTER_API_KEY: 'or-key' },
    },
  );

  assert.equal(res.amount, 75000);
  assert.equal(res.category, 'Food');
  assert.equal(res.meta?.provider, 'gemini');
  assert.equal(res.meta?.tier, 1);
  assert.equal(res.meta?.fallbackUsed, false);
});

test('routeChat falls back from Gemini 429 to Tier 2 Groq', async () => {
  const mockFetch: typeof fetch = async (input) => {
    const url = String(input);

    if (url.includes('generativelanguage.googleapis.com')) {
      return jsonResponse({ error: 'rate limit' }, 429);
    }

    if (url.includes('api.groq.com')) {
      return jsonResponse({
        choices: [
          {
            message: {
              content: JSON.stringify({
                date: '2026-12-05',
                category: 'Food',
                amount: 25000,
                description: 'Kopi',
                type: 'expense',
                slangExplanation: 'Coffee boost!',
                reply: 'Kopi 25k tercatat via Groq!',
              }),
            },
          },
        ],
      });
    }

    throw new Error(`Unexpected URL: ${url}`);
  };

  const res = await routeChat(
    { message: 'beli kopi 25k', today: '2026-12-05' },
    {
      fetchImpl: mockFetch,
      env: { GEMINI_API_KEY: 'gem-key', GROQ_API_KEY: 'groq-key', OPENROUTER_API_KEY: 'or-key' },
    },
  );

  assert.equal(res.amount, 25000);
  assert.equal(res.meta?.provider, 'groq');
  assert.equal(res.meta?.tier, 2);
  assert.equal(res.meta?.fallbackUsed, true);
  assert.equal(res.meta?.attempts.length, 1);
  assert.equal(res.meta?.attempts[0].status, 429);
});

test('routeChat falls back from Gemini 500 + Groq 429 to Tier 3 OpenRouter', async () => {
  const mockFetch: typeof fetch = async (input) => {
    const url = String(input);

    if (url.includes('generativelanguage.googleapis.com')) {
      return jsonResponse({ error: 'server error' }, 500);
    }

    if (url.includes('api.groq.com')) {
      return jsonResponse({ error: 'rate limit' }, 429);
    }

    if (url.includes('openrouter.ai')) {
      return jsonResponse({
        choices: [
          {
            message: {
              content: JSON.stringify({
                date: '2026-12-05',
                category: 'Transport',
                amount: 18000,
                description: 'Gojek',
                type: 'expense',
                slangExplanation: 'Safe trip!',
                reply: 'Gojek 18k dicatat!',
              }),
            },
          },
        ],
      });
    }

    throw new Error(`Unexpected URL: ${url}`);
  };

  const res = await routeChat(
    { message: 'gojek 18k', today: '2026-12-05' },
    {
      fetchImpl: mockFetch,
      env: { GEMINI_API_KEY: 'gem-key', GROQ_API_KEY: 'groq-key', OPENROUTER_API_KEY: 'or-key' },
    },
  );

  assert.equal(res.amount, 18000);
  assert.equal(res.meta?.provider, 'openrouter');
  assert.equal(res.meta?.tier, 3);
  assert.equal(res.meta?.fallbackUsed, true);
  assert.equal(res.meta?.attempts.length, 2);
});

test('routeChat falls back cleanly to Tier 4 local parser when all external providers fail', async () => {
  const failingFetch: typeof fetch = async () => jsonResponse({ error: 'down' }, 503);

  const res = await routeChat(
    { message: 'beli kopi 28k', today: '2026-12-05' },
    {
      fetchImpl: failingFetch,
      env: { GEMINI_API_KEY: 'gem-key', GROQ_API_KEY: 'groq-key', OPENROUTER_API_KEY: 'or-key' },
    },
  );

  assert.equal(res.amount, 28000);
  assert.equal(res.category, 'Food');
  assert.equal(res.type, 'expense');
  assert.equal(res.meta?.provider, 'local-fallback');
  assert.equal(res.meta?.tier, 4);
  assert.equal(res.meta?.fallbackUsed, true);
  assert.equal(res.meta?.attempts.length, 3);
});

test('routeReceipt and routeCritique fall back to Tier 4 when no keys are configured', async () => {
  const receipt = await routeReceipt(
    { imageDataUrl: 'data:image/png;base64,AAAA', today: '2026-12-05' },
    { env: {} },
  );

  assert.equal(receipt.amount, 0);
  assert.equal(receipt.description, 'Scan Struk / Receipt');
  assert.equal(receipt.meta?.provider, 'local-fallback');
  assert.equal(receipt.meta?.tier, 4);

  const critique = await routeCritique(
    {
      topCategory: 'Food',
      topCategoryAmount: 300000,
      totalExpenses: 500000,
      totalSavings: 1000000,
      savingsTarget: 5000000,
      daysSinceLastSaving: 4,
    },
    { env: {} },
  );

  assert.equal(critique.critiques.length, 3);
  assert.equal(critique.meta?.provider, 'local-fallback');
  assert.equal(critique.meta?.tier, 4);
});

test('routeChat prioritizes valid BYOK key before server tiers', async () => {
  let calledUrl = '';

  const mockFetch: typeof fetch = async (input) => {
    calledUrl = String(input);

    return jsonResponse({
      choices: [
        {
          message: {
            content: JSON.stringify({
              date: '2026-12-05',
              category: 'Food',
              amount: 45000,
              description: 'Ramen',
              type: 'expense',
              slangExplanation: 'BYOK works!',
              reply: 'Ramen 45k dicatat!',
            }),
          },
        },
      ],
    });
  };

  const res = await routeChat(
    {
      message: 'ramen 45k',
      today: '2026-12-05',
      byok: { provider: 'groq', apiKey: 'user-byok-secret-12345' },
    },
    {
      fetchImpl: mockFetch,
      env: { GEMINI_API_KEY: 'server-gem-key' },
    },
  );

  assert.ok(calledUrl.includes('api.groq.com'));
  assert.equal(res.amount, 45000);
  assert.equal(res.meta?.provider, 'groq');
  assert.equal(res.meta?.tier, 0);
});

test('routeChat extracts multi-transaction JSON array with Rupiah formatting from Tier 1 Gemini', async () => {
  const mockFetch: typeof fetch = async () =>
    jsonResponse({
      candidates: [
        {
          content: {
            parts: [
              {
                text: JSON.stringify({
                  transactions: [
                    {
                      date: '2026-12-06',
                      category: 'Food',
                      amount: '25.000',
                      description: 'Kopi Susu',
                      type: 'expense',
                      slangExplanation: 'Coffee time!',
                    },
                    {
                      date: '2026-12-06',
                      category: 'Transport',
                      amount: '18.000',
                      description: 'Gojek',
                      type: 'expense',
                      slangExplanation: 'Safe ride!',
                    },
                  ],
                  reply: '2 transaksi dicatat!',
                }),
              },
            ],
          },
        },
      ],
    });

  const res = await routeChat(
    { message: 'beli kopi 25k sama gojek 18k', today: '2026-12-06' },
    { fetchImpl: mockFetch, env: { GEMINI_API_KEY: 'gem-key' } },
  );

  assert.equal(res.transactions.length, 2);
  assert.equal(res.transactions[0].amount, 25000);
  assert.equal(res.transactions[1].amount, 18000);
  assert.equal(res.amount, 25000);
  assert.equal(res.meta?.provider, 'gemini');
  assert.equal(res.meta?.tier, 1);
});
