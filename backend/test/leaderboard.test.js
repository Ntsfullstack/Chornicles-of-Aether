import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import { BOARD_RULES, scoreCap } from '../src/leaderboard.js';
import { weekIdOf } from '../src/week.js';

const submit = (env, token, body) => call(env, 'POST', '/api/leaderboard/submit', { token, body });
const run = (o = {}) => ({ board: 'rift_week', class_id: 'warrior', score: 3000, duration_s: 300, level: 20, power: 1500, ...o });

test('sanity check: quá nhanh hoặc điểm vượt trần → 422 rejected', async () => {
  const env = makeEnv();
  const a = await newAccount(env);
  const fast = await submit(env, a.token, run({ duration_s: BOARD_RULES.rift_week.min_duration_s - 1 }));
  assert.equal(fast.status, 422);
  assert.equal(fast.json.ok, false);
  assert.equal(fast.json.error, 'rejected');
  const cap = scoreCap('rift_week', 20, 1500);
  const over = await submit(env, a.token, run({ score: cap + 1 }));
  assert.equal(over.json.error, 'rejected');
  assert.equal((await submit(env, a.token, run({ score: cap }))).status, 200);
  const spireFast = await submit(env, a.token, run({ board: 'spire', score: 5, duration_s: 5 }));
  assert.equal(spireFast.json.error, 'rejected');
  const spireCap = await submit(env, a.token, run({ board: 'spire', score: 101, duration_s: 3000, level: 200, power: 9_000_000 }));
  assert.equal(spireCap.json.error, 'rejected'); // Tháp tối đa 100 tầng
  assert.equal(env.DB.count('leaderboard'), 1);
  // Đầu vào sai kiểu → 400.
  assert.equal((await submit(env, a.token, run({ board: 'arena' }))).status, 400);
  assert.equal((await submit(env, a.token, run({ class_id: 'Bad Class!' }))).status, 400);
  assert.equal((await submit(env, a.token, run({ level: 0 }))).status, 400);
  assert.equal((await submit(env, null, run())).status, 401);
});

test('xếp hạng, giữ điểm tốt nhất, percentile và me', async () => {
  const env = makeEnv();
  const players = [];
  for (let i = 0; i < 4; i++) players.push(await newAccount(env));
  const scores = [1000, 4000, 2500, 4000];
  const durations = [300, 400, 300, 350]; // P1 và P3 cùng 4000: P3 nhanh hơn → hạng trên
  const res = [];
  for (let i = 0; i < 4; i++) {
    res.push(await submit(env, players[i].token, run({ score: scores[i], duration_s: durations[i], name: `Người ${i}` })));
  }
  assert.deepEqual(res[0].json, { ok: true, rank: 1, percentile: 100 }); // lúc nộp chỉ có 1 người
  assert.equal(res[3].json.rank, 1);

  // Nộp điểm kém hơn không ghi đè thành tích tốt nhất.
  const worse = await submit(env, players[1].token, run({ score: 10, duration_s: 100 }));
  assert.deepEqual(worse.json, { ok: true, rank: 2, percentile: 50 });

  const board = await call(env, 'GET', '/api/leaderboard/rift_week/warrior', { token: players[0].token });
  assert.equal(board.status, 200);
  assert.equal(board.json.week_id, weekIdOf(Date.now()));
  assert.deepEqual(board.json.entries, [
    { rank: 1, name: 'Người 3', score: 4000, level: 20 },
    { rank: 2, name: 'Người 1', score: 4000, level: 20 },
    { rank: 3, name: 'Người 2', score: 2500, level: 20 },
    { rank: 4, name: 'Người 0', score: 1000, level: 20 },
  ]);
  assert.deepEqual(board.json.me, { rank: 4, percentile: 100 });

  // Điểm cao hơn thì cập nhật.
  const better = await submit(env, players[0].token, run({ score: 5000, duration_s: 500, name: 'Người 0' }));
  assert.deepEqual(better.json, { ok: true, rank: 1, percentile: 25 });

  // Lớp khác / tuần khác / không có thành tích → me null.
  const other = await call(env, 'GET', '/api/leaderboard/rift_week/mage', { token: players[0].token });
  assert.deepEqual(other.json, { ok: true, week_id: weekIdOf(Date.now()), entries: [], me: null });
  const old = await call(env, 'GET', '/api/leaderboard/rift_week/warrior?week=2020-W01', { token: players[0].token });
  assert.deepEqual(old.json, { ok: true, week_id: '2020-W01', entries: [], me: null });
  assert.equal((await call(env, 'GET', '/api/leaderboard/rift_week/warrior?week=bad', { token: players[0].token })).status, 400);
  assert.equal((await call(env, 'GET', '/api/leaderboard/nope/warrior', { token: players[0].token })).status, 400);
});

test('tên mặc định khi client không gửi name; top 50', async () => {
  const env = makeEnv();
  const ps = [];
  for (let i = 0; i < 55; i++) {
    const p = await newAccount(env);
    ps.push(p);
    await submit(env, p.token, run({ score: 100 + i, class_id: 'ranger' }));
  }
  const r = await call(env, 'GET', '/api/leaderboard/rift_week/ranger', { token: ps[0].token });
  assert.equal(r.json.entries.length, 50);
  assert.equal(r.json.entries[0].score, 154);
  assert.equal(r.json.entries[49].rank, 50);
  assert.match(r.json.entries[0].name, /^Lữ Khách [0-9A-F]{4}$/);
  assert.deepEqual(r.json.me, { rank: 55, percentile: 100 });
  const top = await call(env, 'GET', '/api/leaderboard/rift_week/ranger', { token: ps[54].token });
  assert.deepEqual(top.json.me, { rank: 1, percentile: 1.82 });
});
