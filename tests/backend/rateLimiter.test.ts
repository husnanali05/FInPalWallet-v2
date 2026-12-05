import assert from 'node:assert/strict';
import test from 'node:test';
import { createRateLimiter } from '../../api/_lib/rateLimiter';

test('rateLimiter allows requests up to limit, blocks excess, and resets after window', () => {
  const limiter = createRateLimiter({ maxRequests: 3, windowMs: 1000 });
  const t0 = 1_000_000;

  const r1 = limiter.check('1.2.3.4', t0);
  const r2 = limiter.check('1.2.3.4', t0 + 100);
  const r3 = limiter.check('1.2.3.4', t0 + 200);
  const r4 = limiter.check('1.2.3.4', t0 + 300);

  assert.equal(r1.allowed, true);
  assert.equal(r1.remaining, 2);
  assert.equal(r2.allowed, true);
  assert.equal(r3.allowed, true);
  assert.equal(r3.remaining, 0);
  assert.equal(r4.allowed, false);
  assert.ok(r4.resetAfterSec >= 1);

  // Separate IP is unaffected
  const otherIp = limiter.check('5.6.7.8', t0 + 300);
  assert.equal(otherIp.allowed, true);

  // Window expiration allows requests again
  const afterWindow = limiter.check('1.2.3.4', t0 + 1200);
  assert.equal(afterWindow.allowed, true);
});
