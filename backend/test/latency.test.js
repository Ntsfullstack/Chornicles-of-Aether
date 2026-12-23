// Đo latency từng handler trên mock D1 (chỉ mang tính tham khảo: D1 thật còn cộng thêm độ trễ mạng/DB).
import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';

const BUDGET_MS = 150;
const ROUNDS = 20;

test('latency: mỗi handler < 150 ms trên mock (tham khảo)', async (t) => {
  const env = makeEnv();
  // Dữ liệu nền: 200 người chơi trên bảng và có ghost.
  const ps = [];
  for (let i = 0; i < 200; i++) {
    const p = await newAccount(env);
    ps.push(p);
    await call(env, 'POST', '/api/leaderboard/submit', { token: p.token, body: { board: 'rift_week', class_id: 'warrior', score: 100 + i, duration_s: 300, level: 20, power: 1000 + i } });
    await call(env, 'POST', '/api/ghost/upload', { token: p.token, body: { class_id: 'warrior', level: 20, power: 1000 + i, snapshot: { stats: { hp: i }, equipment: {}, schools: ['fire', 'ice'], name: 'P' + i } } });
  }
  const me = ps[0];
  const saveData = { blob: 'x'.repeat(64 * 1024) };
  let base = 0;
  const cases = {
    'POST /api/auth/device': () => call(env, 'POST', '/api/auth/device', { body: { device_id: me.device_id, platform: 'android' } }),
    'POST /api/auth/recover': () => call(env, 'POST', '/api/auth/recover', { body: { recovery_code: me.recovery_code, device_id: me.device_id } }),
    'POST /api/auth/link': () => call(env, 'POST', '/api/auth/link', { token: me.token, body: { provider: 'play_games', provider_id: 'pg-me' } }),
    'POST /api/save': async () => {
      const r = await call(env, 'POST', '/api/save', { token: me.token, body: { slot: 0, updated_at: base + 1, base_updated_at: base, data: saveData } });
      base = r.json.updated_at;
      return r;
    },
    'GET /api/save': () => call(env, 'GET', '/api/save?slot=0', { token: me.token }),
    'GET /api/mutator/current': () => call(env, 'GET', '/api/mutator/current'),
    'POST /api/leaderboard/submit': () => call(env, 'POST', '/api/leaderboard/submit', { token: me.token, body: { board: 'rift_week', class_id: 'warrior', score: 250, duration_s: 300, level: 20, power: 1000 } }),
    'GET /api/leaderboard/:board/:class_id': () => call(env, 'GET', '/api/leaderboard/rift_week/warrior', { token: me.token }),
    'POST /api/ghost/upload': () => call(env, 'POST', '/api/ghost/upload', { token: me.token, body: { class_id: 'warrior', level: 20, power: 1000, snapshot: { stats: {}, equipment: {}, schools: [], name: 'Me' } } }),
    'GET /api/ghost/match': () => call(env, 'GET', '/api/ghost/match?power=1100&class_id=warrior', { token: me.token }),
    'GET /api/mail': () => call(env, 'GET', '/api/mail', { token: me.token }),
    'POST /api/mail/claim': () => call(env, 'POST', '/api/mail/claim', { token: me.token, body: { id: 'deadbeefdeadbeef' } }),
    'GET /api/season/current': () => call(env, 'GET', '/api/season/current'),
  };
  const lines = [];
  for (const [name, fn] of Object.entries(cases)) {
    await fn(); // warm-up
    const times = [];
    for (let i = 0; i < ROUNDS; i++) {
      const r = await fn();
      assert.ok(r.status < 500, `${name} trả ${r.status}`);
      times.push(r.ms);
    }
    times.sort((x, y) => x - y);
    const avg = times.reduce((s, x) => s + x, 0) / times.length;
    const p95 = times[Math.floor(times.length * 0.95) - 1];
    lines.push(`${name.padEnd(40)} avg ${avg.toFixed(2)} ms  p95 ${p95.toFixed(2)} ms`);
    assert.ok(avg < BUDGET_MS, `${name} trung bình ${avg.toFixed(1)} ms ≥ ${BUDGET_MS} ms`);
  }
  // DELETE đo một lần (xoá tài khoản thật).
  const del = await call(env, 'DELETE', '/api/account', { token: ps[1].token });
  assert.equal(del.status, 200);
  lines.push(`${'DELETE /api/account'.padEnd(40)} 1 lần ${del.ms.toFixed(2)} ms`);
  for (const l of lines) t.diagnostic(l);
});
