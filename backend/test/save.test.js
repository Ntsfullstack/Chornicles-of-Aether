import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';

const save = (env, token, body) => call(env, 'POST', '/api/save', { token, body });

test('save: GET slot trống → updated_at 0, data null', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const r = await call(env, 'GET', '/api/save?slot=2', { token: a.token });
  assert.deepEqual(r.json, { ok: true, slot: 2, updated_at: 0, data: null });
});

test('save: ghi rồi đọc lại đúng dữ liệu', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const data = { version: 2, slots: [{ name: 'Lam', level: 12, gold: 999 }], text: 'Làng Lam Vụ ✓' };
  const w = await save(env, a.token, { slot: 1, updated_at: 1798000000, base_updated_at: 0, data });
  assert.deepEqual(w.json, { ok: true, updated_at: 1798000000 });
  const r = await call(env, 'GET', '/api/save?slot=1', { token: a.token });
  assert.deepEqual(r.json, { ok: true, slot: 1, updated_at: 1798000000, data });
  // Ghi tiếp với base đúng → OK. Godot gửi số dạng 1.0 cũng được.
  const w2 = await save(env, a.token, { slot: 1.0, updated_at: 1798000500, base_updated_at: 1798000000, data: { v: 3 } });
  assert.equal(w2.json.updated_at, 1798000500);
  // updated_at client nhỏ hơn bản cũ → server vẫn tăng đơn điệu.
  const w3 = await save(env, a.token, { slot: 1, updated_at: 5, base_updated_at: 1798000500, data: { v: 4 } });
  assert.equal(w3.json.updated_at, 1798000501);
});

test('save: server mới hơn base_updated_at → 409 conflict kèm bản server', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  await save(env, a.token, { slot: 0, updated_at: 2000, base_updated_at: 0, data: { from: 'phone' } });
  const c = await save(env, a.token, { slot: 0, updated_at: 2500, base_updated_at: 1000, data: { from: 'tablet' } });
  assert.equal(c.status, 409);
  assert.deepEqual(c.json, { ok: false, error: 'conflict', server_updated_at: 2000, server_data: { from: 'phone' } });
  // Thiết bị chưa từng đồng bộ (base 0) cũng bị chặn, không ghi đè mù.
  assert.equal((await save(env, a.token, { slot: 0, updated_at: 9999, base_updated_at: 0, data: {} })).status, 409);
  const r = await call(env, 'GET', '/api/save?slot=0', { token: a.token });
  assert.deepEqual(r.json.data, { from: 'phone' });
  // Người chơi chọn "giữ bản cục bộ": gửi lại với base = server_updated_at.
  const ok = await save(env, a.token, { slot: 0, updated_at: 2600, base_updated_at: 2000, data: { from: 'tablet' } });
  assert.equal(ok.status, 200);
});

test('save: tài khoản khác không đọc/ghi được save của nhau', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const b = await newAccount(env);
  await save(env, a.token, { slot: 0, updated_at: 100, base_updated_at: 0, data: { owner: 'A' } });
  const rb = await call(env, 'GET', '/api/save?slot=0', { token: b.token });
  assert.deepEqual(rb.json, { ok: true, slot: 0, updated_at: 0, data: null });
  // B ghi slot 0 → chỉ vào hàng của B, không chạm A.
  const wb = await save(env, b.token, { slot: 0, updated_at: 50, base_updated_at: 0, data: { owner: 'B' } });
  assert.equal(wb.status, 200);
  assert.deepEqual((await call(env, 'GET', '/api/save?slot=0', { token: a.token })).json.data, { owner: 'A' });
  assert.deepEqual((await call(env, 'GET', '/api/save?slot=0', { token: b.token })).json.data, { owner: 'B' });
  // Không có cách nào chỉ định account khác: field lạ trong body bị bỏ qua.
  await save(env, b.token, { account_id: a.account_id, slot: 0, updated_at: 60, base_updated_at: 50, data: { owner: 'B2' } });
  assert.deepEqual((await call(env, 'GET', '/api/save?slot=0', { token: a.token })).json.data, { owner: 'A' });
});

test('save: body > 256 KB → 413 too_large', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const big = 'x'.repeat(256 * 1024);
  const r = await save(env, a.token, { slot: 0, updated_at: 1, base_updated_at: 0, data: { big } });
  assert.equal(r.status, 413);
  assert.deepEqual(r.json, { ok: false, error: 'too_large' });
  assert.equal(env.DB.count('saves'), 0);
  // Ngay dưới giới hạn thì được.
  const fit = await save(env, a.token, { slot: 0, updated_at: 1, base_updated_at: 0, data: { big: 'x'.repeat(200 * 1024) } });
  assert.equal(fit.status, 200);
});

test('save: kiểm tra slot và field', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  assert.equal((await call(env, 'GET', '/api/save', { token: a.token })).status, 400);
  assert.equal((await call(env, 'GET', '/api/save?slot=99', { token: a.token })).status, 400);
  assert.equal((await call(env, 'GET', '/api/save?slot=-1', { token: a.token })).status, 400);
  assert.equal((await save(env, a.token, { slot: 1.5, updated_at: 1, base_updated_at: 0, data: {} })).status, 400);
  assert.equal((await save(env, a.token, { slot: 0, updated_at: 1, base_updated_at: 0 })).status, 400);
  assert.equal((await save(env, a.token, { slot: 0, base_updated_at: 0, data: {} })).status, 400);
});
