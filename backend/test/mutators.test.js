import test from 'node:test';
import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { fileURLToPath } from 'node:url';
import { makeEnv, call } from './helpers.js';
import { MUTATOR_POOL, mutatorsForWeek, pickIndices, validatePool, currentMutators } from '../src/mutators.js';
import { isoWeekOf, weekIdOf, parseWeekId, weekStartMs, previousWeekId } from '../src/week.js';
import { poolJsonText } from '../scripts/gen-pool.mjs';

test('pool: 8–10 mutator, chỉ dùng effect key hợp lệ, có name/desc tiếng Việt', () => {
  assert.ok(MUTATOR_POOL.length >= 8 && MUTATOR_POOL.length <= 10);
  assert.deepEqual(validatePool(), []);
});

test('mutators.pool.json trùng khớp byte-for-byte với MUTATOR_POOL', () => {
  const file = readFileSync(fileURLToPath(new URL('../mutators.pool.json', import.meta.url)), 'utf8');
  assert.equal(file, poolJsonText(), 'chạy `npm run gen:pool` để sinh lại');
  assert.deepEqual(JSON.parse(file), MUTATOR_POOL);
});

test('tuần ISO-8601', () => {
  assert.equal(weekIdOf(Date.UTC(2026, 11, 23)), '2026-W52'); // Thứ Tư
  assert.equal(weekIdOf(Date.UTC(2026, 11, 21, 0, 0, 0)), '2026-W52'); // Thứ Hai 00:00
  assert.equal(weekIdOf(Date.UTC(2026, 11, 20, 23, 59, 59)), '2026-W51'); // Chủ Nhật 23:59:59
  assert.equal(weekIdOf(Date.UTC(2026, 11, 28)), '2026-W53'); // 2026 có 53 tuần
  assert.equal(weekIdOf(Date.UTC(2027, 0, 1)), '2026-W53');
  assert.equal(weekIdOf(Date.UTC(2027, 0, 4)), '2027-W01');
  assert.equal(weekIdOf(Date.UTC(2026, 0, 1)), '2026-W01');
  assert.deepEqual(parseWeekId('2026-W53'), { iso_year: 2026, iso_week: 53 });
  assert.equal(parseWeekId('2027-W53'), null); // 2027 chỉ có 52 tuần
  assert.equal(parseWeekId('2026-52'), null);
  assert.equal(weekStartMs(2027, 1), Date.UTC(2027, 0, 4));
  assert.equal(previousWeekId('2027-W01'), '2026-W53');
});

test('công thức contract cho các tuần đã biết', () => {
  const n = MUTATOR_POOL.length;
  // 2026-W52: base = 2026*53 + 52 = 107430
  const w52 = mutatorsForWeek(2026, 52);
  assert.equal(w52.week_id, '2026-W52');
  assert.equal(w52.seed, 202652);
  assert.deepEqual(w52.rules, [MUTATOR_POOL[107430 % n], MUTATOR_POOL[107437 % n]]);
  assert.equal(w52.ends_at, Date.UTC(2026, 11, 28) / 1000);
  // 2027-W01: base = 2027*53 + 1 = 107432
  const w01 = mutatorsForWeek(2027, 1);
  assert.equal(w01.seed, 202701);
  assert.deepEqual(w01.rules, [MUTATOR_POOL[107432 % n], MUTATOR_POOL[107439 % n]]);
  assert.equal(w01.ends_at, Date.UTC(2027, 0, 11) / 1000);
  // Với pool 10 hiện tại: ghi rõ id để client đối chiếu.
  if (n === 10) {
    assert.deepEqual(w52.rules.map((m) => m.id), ['fire_x25', 'blessing_plus']);
    assert.deepEqual(w01.rules.map((m) => m.id), ['vampiric_only', 'elemental_storm']);
    assert.deepEqual(mutatorsForWeek(2026, 53).rules.map((m) => m.id), ['enemy_explode', 'glass_cannon']);
  }
});

test('rule B trùng A thì lấy phần tử kế tiếp', () => {
  // N = 7: (base + 7) % 7 == base % 7 → luôn trùng.
  const [a, b] = pickIndices(2026, 52, 7);
  assert.equal(a, 107430 % 7);
  assert.equal(b, (a + 1) % 7);
  for (let w = 1; w <= 52; w++) {
    const [x, y] = pickIndices(2030, w);
    assert.notEqual(x, y);
  }
});

test('GET /api/mutator/current: tất định, khớp công thức tuần hiện tại', async () => {
  const env = makeEnv();
  const a = await call(env, 'GET', '/api/mutator/current');
  const b = await call(env, 'GET', '/api/mutator/current');
  assert.equal(a.status, 200);
  assert.deepEqual(a.json, b.json);
  const { iso_year, iso_week } = isoWeekOf(Date.now());
  assert.deepEqual(a.json, { ok: true, ...mutatorsForWeek(iso_year, iso_week) });
  assert.deepEqual(currentMutators(Date.now()).rules, a.json.rules);
  assert.ok(a.json.ends_at > Date.now() / 1000);
  assert.equal(a.json.rules.length, 2);
});
