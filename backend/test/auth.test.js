import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import { sha256Hex } from '../src/crypto.js';
import { providerSetup, gameCenterBody } from './provider_fixtures.js';

test('auth/device: tạo tài khoản, token 32 byte hex, mã khôi phục 8 ký tự', async () => {
  const env = makeEnv();
  const r = await call(env, 'POST', '/api/auth/device', { body: { device_id: 'device-AAAA-0001', platform: 'android' } });
  assert.equal(r.status, 200);
  assert.equal(r.json.ok, true);
  assert.match(r.json.account_id, /^acc_[0-9a-f]{24}$/);
  assert.match(r.json.session_token, /^[0-9a-f]{64}$/);
  assert.match(r.json.recovery_code, /^[A-HJ-NP-Z2-9]{8}$/);
  // Chỉ lưu hash của token, không lưu token gốc.
  assert.equal(env.DB.count('sessions', 'token_hash = ?', r.json.session_token), 0);
  assert.equal(env.DB.count('sessions', 'token_hash = ?', await sha256Hex(r.json.session_token)), 1);
  // device_id cũng không lưu dạng gốc.
  assert.equal(env.DB.count('devices', 'device_hash = ?', 'device-AAAA-0001'), 0);
});

test('auth/device: cùng thiết bị → cùng tài khoản và cùng mã khôi phục (tạo một lần)', async () => {
  const env = makeEnv();
  const body = { device_id: 'same-device-123', platform: 'ios' };
  const a = await call(env, 'POST', '/api/auth/device', { body });
  const b = await call(env, 'POST', '/api/auth/device', { body });
  assert.equal(a.json.account_id, b.json.account_id);
  assert.equal(a.json.recovery_code, b.json.recovery_code);
  assert.notEqual(a.json.session_token, b.json.session_token);
  assert.equal(env.DB.count('accounts'), 1);
});

test('auth/device: kiểm tra đầu vào', async () => {
  const env = makeEnv();
  assert.equal((await call(env, 'POST', '/api/auth/device', { body: { device_id: 'x', platform: 'pc' } })).status, 400);
  assert.equal((await call(env, 'POST', '/api/auth/device', { body: { device_id: 'device-long-enough', platform: 'xbox' } })).json.error, 'bad_request');
  const bad = await call(env, 'POST', '/api/auth/device', { raw: '{not json' });
  assert.equal(bad.status, 400);
  assert.deepEqual(bad.json, { ok: false, error: 'bad_json' });
});

test('mã khôi phục duy nhất qua nhiều tài khoản', async () => {
  const env = makeEnv();
  const codes = new Set();
  for (let i = 0; i < 60; i++) codes.add((await newAccount(env)).recovery_code);
  assert.equal(codes.size, 60);
});

test('auth/recover: thiết bị mới lấy lại tài khoản bằng mã khôi phục', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  await call(env, 'POST', '/api/save', { token: a.token, body: { slot: 0, updated_at: 100, base_updated_at: 0, data: { hero: 'A' } } });

  const code = a.recovery_code.toLowerCase().replace(/(.{4})/, '$1-'); // chấp nhận chữ thường và gạch nối
  const r = await call(env, 'POST', '/api/auth/recover', { body: { recovery_code: code, device_id: 'brand-new-phone-01' } });
  assert.equal(r.status, 200);
  assert.equal(r.json.account_id, a.account_id);
  assert.match(r.json.session_token, /^[0-9a-f]{64}$/);
  const g = await call(env, 'GET', '/api/save?slot=0', { token: r.json.session_token });
  assert.deepEqual(g.json.data, { hero: 'A' });
  // Từ giờ thiết bị mới đăng nhập device cũng vào đúng tài khoản cũ.
  const d = await call(env, 'POST', '/api/auth/device', { body: { device_id: 'brand-new-phone-01', platform: 'android' } });
  assert.equal(d.json.account_id, a.account_id);

  const miss = await call(env, 'POST', '/api/auth/recover', { body: { recovery_code: 'ZZZZ2222', device_id: 'brand-new-phone-02' } });
  assert.equal(miss.status, 404);
  assert.equal(miss.json.error, 'not_found');
  const bad = await call(env, 'POST', '/api/auth/recover', { body: { recovery_code: 'IIII0000', device_id: 'brand-new-phone-02' } });
  assert.equal(bad.status, 400);
});

test('auth/link: Game Center / Play Games (đã xác minh); không cho hai tài khoản cùng provider_id', async () => {
  const fx = await providerSetup();
  try {
    const env = makeEnv(fx.env);
    const a = await newAccount(env, 'ios');
    const b = await newAccount(env, 'ios');
    const gc = await gameCenterBody(fx.apple.privateKey, { player_id: 'G:1234' });
    const r = await call(env, 'POST', '/api/auth/link', { token: a.token, body: gc });
    assert.deepEqual(r.json, { ok: true });
    assert.equal(env.DB.count('accounts', 'game_center_id = ?', 'G:1234'), 1);
    assert.equal((await call(env, 'POST', '/api/auth/link', { token: a.token, body: await gameCenterBody(fx.apple.privateKey, { player_id: 'G:1234' }) })).status, 200);
    const c = await call(env, 'POST', '/api/auth/link', { token: b.token, body: await gameCenterBody(fx.apple.privateKey, { player_id: 'G:1234' }) });
    assert.equal(c.status, 409);
    assert.equal(c.json.error, 'already_linked');
    // Play Games: provider_id = sub của ID token đã kiểm.
    const pg = await call(env, 'POST', '/api/auth/link', { token: b.token, body: { provider: 'play_games', id_token: await fx.idToken({ sub: 'pg-777' }) } });
    assert.deepEqual(pg.json, { ok: true });
    assert.equal(env.DB.count('accounts', 'account_id = ? AND play_games_id = ?', b.account_id, 'pg-777'), 1);
    // provider_id client tự gửi KHÔNG còn được tin.
    const legacy = await call(env, 'POST', '/api/auth/link', { token: a.token, body: { provider: 'play_games', provider_id: 'x' } });
    assert.equal(legacy.status, 400);
    assert.equal((await call(env, 'POST', '/api/auth/link', { token: b.token, body: { provider: 'steam', provider_id: 'x' } })).status, 400);
    assert.equal((await call(env, 'POST', '/api/auth/link', { body: { provider: 'play_games', provider_id: 'x' } })).status, 401);
  } finally {
    fx.net.restore();
  }
});

test('Bearer thiếu / sai → 401 unauthorized', async () => {
  const env = makeEnv();
  const none = await call(env, 'GET', '/api/save?slot=0');
  assert.equal(none.status, 401);
  assert.deepEqual(none.json, { ok: false, error: 'unauthorized' });
  assert.equal((await call(env, 'GET', '/api/save?slot=0', { token: 'f'.repeat(64) })).status, 401);
  assert.equal((await call(env, 'GET', '/api/save?slot=0', { headers: { Authorization: 'Basic abc' } })).status, 401);
});

test('CORS, OPTIONS, 404/405 và không lộ stack trace', async () => {
  const env = makeEnv();
  const opt = await call(env, 'OPTIONS', '/api/save');
  assert.equal(opt.status, 204);
  assert.equal(opt.headers.get('Access-Control-Allow-Origin'), '*');
  assert.match(opt.headers.get('Access-Control-Allow-Headers'), /Authorization/);
  const nf = await call(env, 'GET', '/api/nope');
  assert.equal(nf.status, 404);
  assert.deepEqual(nf.json, { ok: false, error: 'not_found' });
  assert.equal(nf.headers.get('Access-Control-Allow-Origin'), '*');
  const m = await call(env, 'PUT', '/api/save');
  assert.equal(m.status, 405);

  // DB hỏng → 500 {ok:false,error:"internal"} và không có stack.
  const broken = { DB: { prepare() { throw new Error('boom SECRET at file.js:1:1'); } } };
  const origErr = console.error;
  console.error = () => {};
  try {
    const r = await call(broken, 'GET', '/api/season/current');
    assert.equal(r.status, 500);
    assert.deepEqual(r.json, { ok: false, error: 'internal' });
  } finally {
    console.error = origErr;
  }
});
