import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import { EVENT_SCHEMA, MAX_EVENTS, analyticsAccountHash, runAnalyticsCron, dayOf } from '../src/analytics.js';
import { runDailyCron } from '../src/index.js';

const batch = (env, token, events, extra = {}) => call(env, 'POST', '/api/analytics/batch', { token, body: { events }, ...extra });
const now = () => Math.floor(Date.now() / 1000);

test('analytics/batch: allowlist tên + prop, lưu hash tài khoản, cần đăng nhập', async () => {
  assert.deepEqual(Object.keys(EVENT_SCHEMA).sort(), ['dungeon_clear', 'purchase_stub_tapped', 'rift_run_end', 'season_level', 'session_start', 'spire_floor', 'tutorial_stage', 'village_upgrade']);
  const env = makeEnv();
  const a = await newAccount(env);
  const t = now();
  const r = await batch(env, a.token, [
    { name: 'session_start', t },
    { name: 'rift_run_end', t, props: { rooms: 5, duration_s: 321, weekly: true, email: 'x@y.z' } },
    { name: 'village_upgrade', t, props: { building: 'forge', level: 3 } },
    { name: 'hack_the_planet', t, props: { a: 1 } },
    { name: 'spire_floor', t: t - 400 * 86400, props: { floor: 'NaN?' } },
    'garbage',
  ]);
  assert.equal(r.status, 200);
  assert.deepEqual(r.json, { ok: true, accepted: 4, dropped: 2 });
  assert.equal(env.DB.count('analytics_events'), 4);
  assert.equal(env.DB.count('analytics_events', 'account_hash = ?', a.account_id), 0, 'không lưu account_id gốc');
  assert.equal(env.DB.count('analytics_events', 'account_hash = ?', await analyticsAccountHash(env, a.account_id)), 4);
  const row = env.DB.db.prepare("SELECT props FROM analytics_events WHERE name = 'rift_run_end'").get();
  assert.deepEqual(JSON.parse(row.props), { rooms: 5, duration_s: 321, weekly: true });
  const spire = env.DB.db.prepare("SELECT props, t FROM analytics_events WHERE name = 'spire_floor'").get();
  assert.deepEqual(JSON.parse(spire.props), {});
  assert.ok(Math.abs(spire.t - t) < 5, 't quá cũ → giờ server');

  assert.equal((await batch(env, null, [{ name: 'session_start' }])).status, 401);
  assert.equal((await call(env, 'POST', '/api/analytics/batch', { token: a.token, body: { events: 'x' } })).status, 400);
});

test('analytics/batch: tối đa 50 sự kiện và 32 KB', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const ev = { name: 'season_level', t: now(), props: { level: 2 } };
  assert.equal((await batch(env, a.token, Array(MAX_EVENTS).fill(ev))).json.accepted, 50);
  const many = await batch(env, a.token, Array(MAX_EVENTS + 1).fill(ev));
  assert.equal(many.status, 413);
  assert.equal(many.json.error, 'too_many_events');
  const big = await batch(env, a.token, [{ name: 'purchase_stub_tapped', props: { product: 'x'.repeat(33 * 1024) } }]);
  assert.equal(big.status, 413);
  assert.equal(big.json.error, 'too_large');
  assert.equal(env.DB.count('analytics_events'), 50);
});

test('analytics cron: gộp theo ngày (count, uniques, avg/p50/p90 duration_s), xoá thô > 30 ngày, xoá theo tài khoản', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const b = await newAccount(env);
  const t = now();
  const durs = [100, 200, 300, 400, 500, 600, 700, 800, 900, 1000];
  await batch(env, a.token, durs.slice(0, 5).map((d) => ({ name: 'rift_run_end', t, props: { rooms: 5, duration_s: d, weekly: d % 200 === 0 } })));
  await batch(env, b.token, durs.slice(5).map((d) => ({ name: 'rift_run_end', t, props: { rooms: 3, duration_s: d, weekly: false } })));
  await batch(env, b.token, [{ name: 'session_start', t }, { name: 'session_start', t }]);

  const res = await runAnalyticsCron(env, t);
  assert.equal(res.days, 1);
  const day = dayOf(t);
  const rift = env.DB.db.prepare('SELECT * FROM analytics_daily WHERE day = ? AND name = ?').get(day, 'rift_run_end');
  assert.equal(rift.count, 10);
  assert.equal(rift.uniques, 2);
  const agg = JSON.parse(rift.aggregates);
  assert.equal(agg.duration_s.avg, 550);
  assert.equal(agg.duration_s.p50, 500);
  assert.equal(agg.duration_s.p90, 900);
  assert.equal(agg.duration_s.max, 1000);
  assert.equal(agg.rooms.avg, 4);
  assert.equal(agg.weekly_true, 2);
  const ss = env.DB.db.prepare('SELECT * FROM analytics_daily WHERE day = ? AND name = ?').get(day, 'session_start');
  assert.equal(ss.count, 2);
  assert.equal(ss.uniques, 1);
  // Chạy lại không nhân đôi.
  await runAnalyticsCron(env, t);
  assert.equal(env.DB.db.prepare('SELECT count FROM analytics_daily WHERE day = ? AND name = ?').get(day, 'rift_run_end').count, 10);

  // Admin đọc bảng tổng hợp.
  const adminEnv = { ...env, ADMIN_TOKEN: 'admin-token-0123456789abcdef' };
  const d = await call(adminEnv, 'GET', `/api/admin/analytics/daily?from=${day}&to=${day}`, { headers: { 'X-Admin-Token': 'admin-token-0123456789abcdef' } });
  assert.equal(d.status, 200);
  assert.equal(d.json.rows.length, 2);

  // Xoá tài khoản A → sự kiện thô của A biến mất; tổng hợp (ẩn danh) giữ lại.
  assert.equal((await call(env, 'DELETE', '/api/account', { token: a.token })).status, 200);
  assert.equal(env.DB.count('analytics_events'), 7);
  assert.equal(env.DB.count('analytics_daily'), 2);

  // 31 ngày sau: cron hằng ngày xoá dữ liệu thô.
  const later = await runDailyCron(env, (t + 31 * 86400) * 1000);
  assert.equal(later.analytics.deleted, 7);
  assert.equal(env.DB.count('analytics_events'), 0);
  assert.equal(env.DB.count('analytics_daily'), 2);
});

test('analytics: nhóm rate limit riêng (mặc định 90 lô/giờ/tài khoản)', async () => {
  const env = makeEnv({ RATE_LIMITS_JSON: JSON.stringify({ analytics: [{ scope: 'account', limit: 2, window_s: 3600 }] }) });
  const a = await newAccount(env);
  assert.equal((await batch(env, a.token, [{ name: 'session_start' }])).status, 200);
  assert.equal((await batch(env, a.token, [{ name: 'session_start' }])).status, 200);
  const r = await batch(env, a.token, [{ name: 'session_start' }]);
  assert.equal(r.status, 429);
  assert.ok(Number(r.headers.get('Retry-After')) > 0);
});
