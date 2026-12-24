import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import { DEFAULT_BOARD_RULES, mergeBoardRules, rulesFor } from '../src/board_rules.js';
import { BOARD_RULES } from '../src/leaderboard.js';
import { weekIdOf } from '../src/week.js';

const ADMIN = 'admin-token-0123456789abcdef';
const run = (o = {}) => ({ board: 'rift_week', class_id: 'warrior', score: 3000, duration_s: 300, level: 20, power: 1500, ...o });

test('BOARD_RULES: mặc định giữ nguyên, ghi đè từng field qua BOARD_RULES_JSON, phần sai bị bỏ qua', async () => {
  assert.equal(BOARD_RULES, DEFAULT_BOARD_RULES);
  assert.equal(BOARD_RULES.rift_week.min_duration_s, 60);
  const { rules, errors } = mergeBoardRules({ rift_week: { min_duration_s: 120, bogus: 1 }, spire: { score_max: -1 }, arena: {} });
  assert.equal(rules.rift_week.min_duration_s, 120);
  assert.equal(rules.rift_week.score_base, 5000);
  assert.equal(rules.spire.score_max, 100);
  assert.deepEqual(errors.sort(), ['bad_value:spire.score_max', 'unknown_board:arena', 'unknown_field:rift_week.bogus']);
  const warn = console.warn;
  console.warn = () => {};
  try {
    assert.equal(rulesFor({ BOARD_RULES_JSON: '{broken' }), DEFAULT_BOARD_RULES);
    assert.equal(mergeBoardRules({ rift_week: { min_duration_s: 99999 } }).rules.rift_week.min_duration_s, 60); // min > max → mặc định
  } finally {
    console.warn = warn;
  }

  const env = makeEnv({ BOARD_RULES_JSON: JSON.stringify({ rift_week: { min_duration_s: 400 } }) });
  const a = await newAccount(env);
  const r = await call(env, 'POST', '/api/leaderboard/submit', { token: a.token, body: run({ duration_s: 300 }) });
  assert.equal(r.status, 422);
  assert.equal(r.json.reason, 'too_fast');
  assert.equal((await call(env, 'POST', '/api/leaderboard/submit', { token: a.token, body: run({ duration_s: 400 }) })).status, 200);
  // Không ghi đè → 300 s vẫn hợp lệ.
  const plain = makeEnv();
  const b = await newAccount(plain);
  assert.equal((await call(plain, 'POST', '/api/leaderboard/submit', { token: b.token, body: run() })).status, 200);
});

test('admin/leaderboard/stats: tắt khi chưa đặt ADMIN_TOKEN, 403 khi sai, trả phân bố percentile', async () => {
  const off = makeEnv();
  const r0 = await call(off, 'GET', '/api/admin/leaderboard/stats?board=rift_week', { headers: { 'X-Admin-Token': 'anything-anything' } });
  assert.equal(r0.status, 404);

  const env = makeEnv({ ADMIN_TOKEN: ADMIN });
  assert.equal((await call(env, 'GET', '/api/admin/leaderboard/stats?board=rift_week')).status, 403);
  assert.equal((await call(env, 'GET', '/api/admin/leaderboard/stats?board=rift_week', { headers: { 'X-Admin-Token': ADMIN + 'x' } })).json.error, 'forbidden');

  for (let i = 1; i <= 100; i++) {
    const p = await newAccount(env);
    await call(env, 'POST', '/api/leaderboard/submit', { token: p.token, body: run({ class_id: i % 2 ? 'warrior' : 'mage', score: i * 100, duration_s: 100 + i }) });
  }
  const h = { 'X-Admin-Token': ADMIN };
  const s = await call(env, 'GET', `/api/admin/leaderboard/stats?board=rift_week&week=${weekIdOf(Date.now())}`, { headers: h });
  assert.equal(s.status, 200);
  assert.equal(s.json.count, 100);
  assert.equal(s.json.week_id, weekIdOf(Date.now()));
  assert.equal(s.json.score.min, 100);
  assert.equal(s.json.score.max, 10000);
  assert.equal(s.json.score.p50, 5000);
  assert.equal(s.json.score.p90, 9000);
  assert.equal(s.json.score.p99, 9900);
  assert.equal(s.json.duration_s.p1, 101);
  assert.deepEqual(s.json.by_class, { warrior: 50, mage: 50 });
  assert.equal(s.json.rules.min_duration_s, 60);
  assert.ok(s.json.cap_ratio.max <= 1);
  const m = await call(env, 'GET', '/api/admin/leaderboard/stats?board=rift_week&class_id=mage', { headers: h });
  assert.equal(m.json.count, 50);
  const empty = await call(env, 'GET', '/api/admin/leaderboard/stats?board=spire&week=2020-W01', { headers: h });
  assert.equal(empty.json.count, 0);
  assert.equal(empty.json.score.p50, null);
  assert.equal((await call(env, 'GET', '/api/admin/leaderboard/stats?board=nope', { headers: h })).status, 400);
  assert.equal((await call(env, 'GET', '/api/admin/leaderboard/stats?board=spire&week=bad', { headers: h })).status, 400);
});
