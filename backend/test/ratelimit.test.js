import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import { RATE_LIMITS, limitsFor } from '../src/ratelimit.js';
import { runDailyCron } from '../src/index.js';

const ip = (v) => ({ 'CF-Connecting-IP': v });

test('rate limit auth: 10/phút/IP → 429 rate_limited + Retry-After; IP khác không bị ảnh hưởng', async () => {
  const env = makeEnv();
  assert.equal(RATE_LIMITS.auth[0].limit, 10);
  for (let i = 0; i < 10; i++) {
    const r = await call(env, 'POST', '/api/auth/device', { headers: ip('203.0.113.7'), body: { device_id: `rl-device-${i}-xxxx`, platform: 'pc' } });
    assert.equal(r.status, 200, `lần ${i + 1}`);
  }
  const over = await call(env, 'POST', '/api/auth/device', { headers: ip('203.0.113.7'), body: { device_id: 'rl-device-x-xxxx', platform: 'pc' } });
  assert.equal(over.status, 429);
  assert.equal(over.json.ok, false);
  assert.equal(over.json.error, 'rate_limited');
  assert.ok(over.json.retry_after >= 1 && over.json.retry_after <= 60);
  assert.equal(over.headers.get('Retry-After'), String(over.json.retry_after));
  // recover dùng chung nhóm auth → cũng bị chặn (chống dò mã khôi phục).
  assert.equal((await call(env, 'POST', '/api/auth/recover', { headers: ip('203.0.113.7'), body: { recovery_code: 'ABCDEFGH', device_id: 'rl-device-y-xxxx' } })).status, 429);
  const other = await call(env, 'POST', '/api/auth/device', { headers: ip('198.51.100.1'), body: { device_id: 'rl-device-z-xxxx', platform: 'pc' } });
  assert.equal(other.status, 200);
  // Không lưu IP gốc.
  assert.equal(env.DB.count('rate_limits', "bucket LIKE '%203.0.113.7%'"), 0);
});

test('rate limit theo tài khoản: save 6/phút, leaderboard 20/giờ, ghost 5/ngày', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const b = await newAccount(env);
  let base = 0;
  for (let i = 0; i < 6; i++) {
    const r = await call(env, 'POST', '/api/save', { token: a.token, body: { slot: 0, updated_at: base + 1, base_updated_at: base, data: { i } } });
    assert.equal(r.status, 200);
    base = r.json.updated_at;
  }
  const s7 = await call(env, 'POST', '/api/save', { token: a.token, body: { slot: 0, updated_at: base + 1, base_updated_at: base, data: {} } });
  assert.equal(s7.status, 429);
  assert.equal(s7.json.error, 'rate_limited');
  // Đọc vẫn được; tài khoản khác vẫn ghi được.
  assert.equal((await call(env, 'GET', '/api/save?slot=0', { token: a.token })).status, 200);
  assert.equal((await call(env, 'POST', '/api/save', { token: b.token, body: { slot: 0, updated_at: 1, base_updated_at: 0, data: {} } })).status, 200);

  const run = { board: 'rift_week', class_id: 'warrior', score: 3000, duration_s: 300, level: 20, power: 1500 };
  for (let i = 0; i < 20; i++) assert.equal((await call(env, 'POST', '/api/leaderboard/submit', { token: a.token, body: run })).status, 200);
  const lb = await call(env, 'POST', '/api/leaderboard/submit', { token: a.token, body: run });
  assert.equal(lb.status, 429);
  assert.ok(lb.json.retry_after > 60 && lb.json.retry_after <= 3600);

  const snap = { class_id: 'warrior', level: 20, power: 1500, snapshot: { stats: {}, equipment: {}, schools: [], name: 'A' } };
  for (let i = 0; i < 5; i++) assert.equal((await call(env, 'POST', '/api/ghost/upload', { token: a.token, body: snap })).status, 200);
  const g = await call(env, 'POST', '/api/ghost/upload', { token: a.token, body: snap });
  assert.equal(g.status, 429);
  assert.ok(g.json.retry_after > 3600 && g.json.retry_after <= 86400);
});

test('rate limit: đọc rộng rãi; binding gốc RATE_LIMITER được dùng cho luật IP, lỗi thì về D1', async () => {
  const env = makeEnv();
  for (let i = 0; i < 100; i++) assert.equal((await call(env, 'GET', '/api/season/current', { headers: ip('192.0.2.5') })).status, 200);

  const keys = [];
  const native = makeEnv({ RATE_LIMITER: { async limit({ key }) { keys.push(key); return { success: keys.length <= 2 }; } } });
  assert.equal((await call(native, 'GET', '/api/mutator/current', { headers: ip('192.0.2.9') })).status, 200);
  assert.equal((await call(native, 'GET', '/api/mutator/current', { headers: ip('192.0.2.9') })).status, 200);
  const blocked = await call(native, 'GET', '/api/mutator/current', { headers: ip('192.0.2.9') });
  assert.equal(blocked.status, 429);
  assert.equal(blocked.headers.get('Retry-After'), '60');
  assert.ok(keys[0].startsWith('read:ip:'));
  assert.equal(native.DB.count('rate_limits'), 0, 'có binding thì luật IP không ghi D1');

  const broken = makeEnv({ RATE_LIMITER: { async limit() { throw new Error('binding down'); } } });
  assert.equal((await call(broken, 'GET', '/api/mutator/current', { headers: ip('192.0.2.10') })).status, 200);
  assert.equal(broken.DB.count('rate_limits'), 1, 'binding lỗi → đếm bằng D1');
});

test('rate limit: ghi đè bằng RATE_LIMITS_JSON; JSON hỏng → mặc định; cron dọn bộ đếm hết hạn', async () => {
  const env = makeEnv({ RATE_LIMITS_JSON: JSON.stringify({ save_write: [{ scope: 'account', limit: 1, window_s: 60 }] }) });
  assert.equal(limitsFor(env).save_write[0].limit, 1);
  assert.equal(limitsFor({ RATE_LIMITS_JSON: '{oops' }), RATE_LIMITS);
  const a = await newAccount(env);
  assert.equal((await call(env, 'POST', '/api/save', { token: a.token, body: { slot: 0, updated_at: 1, base_updated_at: 0, data: {} } })).status, 200);
  assert.equal((await call(env, 'POST', '/api/save', { token: a.token, body: { slot: 0, updated_at: 2, base_updated_at: 1, data: {} } })).status, 429);

  const n = env.DB.count('rate_limits');
  assert.ok(n > 0);
  const now = Date.now();
  const res = await runDailyCron(env, now);
  assert.equal(res.rate_limits_deleted, 0, 'cửa sổ còn hiệu lực thì giữ');
  const later = await runDailyCron(env, now + 2 * 86400 * 1000);
  assert.equal(later.rate_limits_deleted, n);
  assert.equal(env.DB.count('rate_limits'), 0);
});
