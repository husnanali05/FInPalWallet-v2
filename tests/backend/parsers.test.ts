import assert from 'node:assert/strict';
import test from 'node:test';
import {
  buildLocalCritiqueFallback,
  extractJsonObject,
  parseLocalChatFallback,
  parseRupiahAmount,
} from '../../api/_lib/parsers';

test('parseRupiahAmount parses Indonesian and shorthand formats accurately', () => {
  assert.equal(parseRupiahAmount('75.000'), 75000);
  assert.equal(parseRupiahAmount('1.500.000'), 1500000);
  assert.equal(parseRupiahAmount('Rp 25.000,00'), 25000);
  assert.equal(parseRupiahAmount('75k'), 75000);
  assert.equal(parseRupiahAmount('1.5jt'), 1500000);
  assert.equal(parseRupiahAmount('30rb'), 30000);
  assert.equal(parseRupiahAmount('30ribu'), 30000);
  assert.equal(parseRupiahAmount(25000), 25000);
  assert.equal(parseRupiahAmount('-100'), 0);
  assert.equal(parseRupiahAmount(null), 0);
  assert.equal(parseRupiahAmount('abc'), 0);
});

test('extractJsonObject handles raw JSON, markdown fences, noisy text, and invalid JSON', () => {
  assert.deepEqual(extractJsonObject('{"amount":75000,"category":"Food"}'), {
    amount: 75000,
    category: 'Food',
  });
  assert.deepEqual(
    extractJsonObject('```json\n{"amount":25000,"type":"expense"}\n```'),
    { amount: 25000, type: 'expense' },
  );
  assert.deepEqual(
    extractJsonObject('Here is the result:\n{"amount":10000}\nHope this helps!'),
    { amount: 10000 },
  );
  assert.equal(extractJsonObject('not valid json at all'), null);
});

test('parseLocalChatFallback extracts expense, income, transport, and chat-only inputs', () => {
  const sate = parseLocalChatFallback('jajan sate 75k', '2026-12-05', 'id');
  assert.equal(sate.amount, 75000);
  assert.equal(sate.category, 'Food');
  assert.equal(sate.type, 'expense');

  const gaji = parseLocalChatFallback('dapat gaji 5jt', '2026-12-05', 'id');
  assert.equal(gaji.amount, 5000000);
  assert.equal(gaji.category, 'Income');
  assert.equal(gaji.type, 'income');

  const gojek = parseLocalChatFallback('naik gojek 18rb', '2026-12-05', 'id');
  assert.equal(gojek.amount, 18000);
  assert.equal(gojek.category, 'Transport');
  assert.equal(gojek.type, 'expense');

  const chatOnly = parseLocalChatFallback('halo', '2026-12-05', 'id');
  assert.equal(chatOnly.amount, 0);
  assert.equal(chatOnly.category, 'Others');
  assert.equal(chatOnly.transactions.length, 0);
  assert.ok(chatOnly.reply.length > 0);
});

test('parseLocalChatFallback extracts multiple transactions in a single message', () => {
  const twoItems = parseLocalChatFallback('tadi beli kopi 25k sama naik gojek 18k', '2026-12-06', 'id');
  assert.equal(twoItems.transactions.length, 2);
  assert.equal(twoItems.transactions[0].amount, 25000);
  assert.equal(twoItems.transactions[0].category, 'Food');
  assert.equal(twoItems.transactions[1].amount, 18000);
  assert.equal(twoItems.transactions[1].category, 'Transport');

  const threeItems = parseLocalChatFallback('gaji 5jt, bayar kos 1.5jt dan bensin 50rb', '2026-12-06', 'id');
  assert.equal(threeItems.transactions.length, 3);
  assert.equal(threeItems.transactions[0].type, 'income');
  assert.equal(threeItems.transactions[0].amount, 5000000);
  assert.equal(threeItems.transactions[1].amount, 1500000);
  assert.equal(threeItems.transactions[2].amount, 50000);
  assert.equal(threeItems.transactions[2].category, 'Transport');
});

test('buildLocalCritiqueFallback returns 3 non-empty friendly tips', () => {
  const tips = buildLocalCritiqueFallback({
    topCategory: 'Food',
    topCategoryAmount: 450000,
    totalExpenses: 700000,
    totalSavings: 500000,
    savingsTarget: 2000000,
    daysSinceLastSaving: 5,
    language: 'id',
  });

  assert.equal(tips.length, 3);

  for (const tip of tips) {
    assert.ok(tip.trim().length > 10);
  }
});
