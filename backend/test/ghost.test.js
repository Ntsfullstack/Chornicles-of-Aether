import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';

const snap = (name) => ({ stats: { hp: 1200, atk: 150 }, equipment: { weapon: 'sword_ur' }, schools: ['fire', 'ice'], name });
const upload = (env, p, class_id, power, name = 'Bóng') =>
  call(env, 'POST', '/api/ghost/upload', { token: p.token, body: { class_id, level: 30, power, snapshot: snap(name) } });

test('ghost: ghép lực chiến gần nhất trong ±15%, không bao giờ là chính mình', async () => {
  const env = makeEnv();
  const me = await newAccount(env);
  const a = await newAccount(env);
  const b = await newAccount(env);
  const c = await newAccount(env);
  const d = await newAccount(env);
  assert.deepEqual((await upload(env, me, 'warrior', 1000, 'Tôi')).json, { ok: true });
  await upload(env, a, 'warrior', 1120, 'An'); // +12%
  await upload(env, b, 'warrior', 960, 'Bình'); // -4% → gần nhất
  await upload(env, c, 'warrior', 1200, 'Cường'); // +20% → ngoài khoảng
  await upload(env, d, 'mage', 1000, 'Dung'); // khác lớp, đúng lực chiến

  const m = await call(env, 'GET', '/api/ghost/match?power=1000&class_id=warrior', { token: me.token });
  assert.equal(m.status, 200);
  assert.equal(m.json.ghost.name, 'Bình');
  assert.equal(m.json.ghost.class_id, 'warrior');
  assert.equal(m.json.ghost.power, 960);
  assert.equal(m.json.ghost.level, 30);
  assert.match(m.json.ghost.account_hash, /^[0-9a-f]{16}$/);
  assert.deepEqual(m.json.ghost.snapshot, snap('Bình'));
  assert.ok(!JSON.stringify(m.json).includes(b.account_id), 'không lộ account_id');

  // b (960) tìm cùng lớp: không ra chính mình, ra "Tôi" (1000).
  const mb = await call(env, 'GET', '/api/ghost/match?power=960&class_id=warrior', { token: b.token });
  assert.equal(mb.json.ghost.name, 'Tôi');

  // Ngoài ±15% của mọi người khác → null.
  const far = await call(env, 'GET', '/api/ghost/match?power=5000&class_id=warrior', { token: me.token });
  assert.deepEqual(far.json, { ok: true, ghost: null });
  // Chỉ có chính mình trong khoảng → null.
  const solo = makeEnv();
  const s = await newAccount(solo);
  await upload(solo, s, 'warrior', 1000);
  assert.deepEqual((await call(solo, 'GET', '/api/ghost/match?power=1000&class_id=warrior', { token: s.token })).json, { ok: true, ghost: null });
  // Lớp không có ai trong khoảng → lấy lớp khác.
  const any = await call(env, 'GET', '/api/ghost/match?power=1000&class_id=cleric', { token: me.token });
  assert.ok(['Bình', 'Dung'].includes(any.json.ghost.name));
  // Thiếu power → 400.
  assert.equal((await call(env, 'GET', '/api/ghost/match?class_id=warrior', { token: me.token })).status, 400);
});

test('ghost: upload lại ghi đè snapshot; snapshot > 16 KB → 413', async () => {
  const env = makeEnv();
  const p = await newAccount(env);
  await upload(env, p, 'warrior', 1000, 'Cũ');
  await upload(env, p, 'warrior', 1100, 'Mới');
  assert.equal(env.DB.count('ghosts'), 1);
  const big = await call(env, 'POST', '/api/ghost/upload', {
    token: p.token,
    body: { class_id: 'warrior', level: 30, power: 1000, snapshot: { ...snap('X'), pad: 'x'.repeat(17 * 1024) } },
  });
  assert.equal(big.status, 413);
  assert.equal(big.json.error, 'too_large');
  assert.equal((await call(env, 'POST', '/api/ghost/upload', { token: p.token, body: { class_id: 'warrior', level: 30, power: 1, snapshot: 'x' } })).status, 400);
});
