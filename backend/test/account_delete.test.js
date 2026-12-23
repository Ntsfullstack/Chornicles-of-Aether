import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import { runWeeklyCron } from '../src/index.js';
import { isoWeekOf, weekStartMs } from '../src/week.js';

test('DELETE /api/account xoá mọi hàng của tài khoản, không đụng tài khoản khác', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const b = await newAccount(env);
  for (const [p, cls] of [[a, 'mage'], [b, 'ranger']]) {
    await call(env, 'POST', '/api/save', { token: p.token, body: { slot: 0, updated_at: 10, base_updated_at: 0, data: { x: 1 } } });
    await call(env, 'POST', '/api/save', { token: p.token, body: { slot: 3, updated_at: 10, base_updated_at: 0, data: { x: 2 } } });
    await call(env, 'POST', '/api/leaderboard/submit', { token: p.token, body: { board: 'rift_week', class_id: cls, score: 100, duration_s: 200, level: 5, power: 100 } });
    await call(env, 'POST', '/api/ghost/upload', { token: p.token, body: { class_id: cls, level: 5, power: 100, snapshot: { stats: {}, equipment: {}, schools: [], name: 'x' } } });
    await call(env, 'POST', '/api/auth/link', { token: p.token, body: { provider: 'play_games', provider_id: 'pg-' + p.account_id } });
  }
  const { iso_year, iso_week } = isoWeekOf(Date.now());
  await runWeeklyCron(env, weekStartMs(iso_year, iso_week) + 7 * 86400000);
  await call(env, 'POST', '/api/auth/device', { body: { device_id: a.device_id, platform: 'android' } }); // phiên thứ 2

  const tables = ['accounts', 'devices', 'sessions', 'saves', 'leaderboard', 'ghosts', 'mail'];
  for (const t of tables) assert.ok(env.DB.count(t, 'account_id = ?', a.account_id) > 0, `trước khi xoá ${t} phải có dữ liệu`);

  const del = await call(env, 'DELETE', '/api/account', { token: a.token });
  assert.equal(del.status, 200);
  assert.deepEqual(del.json, { ok: true });
  for (const t of tables) assert.equal(env.DB.count(t, 'account_id = ?', a.account_id), 0, `bảng ${t} còn dữ liệu`);
  for (const t of tables) assert.ok(env.DB.count(t, 'account_id = ?', b.account_id) > 0, `tài khoản B mất dữ liệu ở ${t}`);

  // Token cũ hết hiệu lực; thiết bị cũ đăng nhập lại thành tài khoản MỚI.
  assert.equal((await call(env, 'GET', '/api/save?slot=0', { token: a.token })).status, 401);
  const again = await call(env, 'POST', '/api/auth/device', { body: { device_id: a.device_id, platform: 'android' } });
  assert.notEqual(again.json.account_id, a.account_id);
  assert.equal((await call(env, 'POST', '/api/auth/recover', { body: { recovery_code: a.recovery_code, device_id: 'zzzz-zzzz-1' } })).status, 404);
  assert.equal((await call(env, 'DELETE', '/api/account')).status, 401);
});
