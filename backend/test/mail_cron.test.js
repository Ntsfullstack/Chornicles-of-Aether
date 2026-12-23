import test from 'node:test';
import assert from 'node:assert/strict';
import { makeEnv, call, newAccount } from './helpers.js';
import worker, { runWeeklyCron } from '../src/index.js';
import { isoWeekOf, weekIdOf, weekStartMs } from '../src/week.js';
import { tierFor } from '../src/leaderboard.js';

function nextMondayMs() {
  const { iso_year, iso_week } = isoWeekOf(Date.now());
  return weekStartMs(iso_year, iso_week) + 7 * 86400000;
}

test('tierFor: Top 1% / 5% / 10% / 50%', () => {
  assert.equal(tierFor(1, 100).tier, 'top1');
  assert.equal(tierFor(2, 100).tier, 'top5');
  assert.equal(tierFor(5, 100).tier, 'top5');
  assert.equal(tierFor(6, 100).tier, 'top10');
  assert.equal(tierFor(10, 100).tier, 'top10');
  assert.equal(tierFor(11, 100).tier, 'top50');
  assert.equal(tierFor(50, 100).tier, 'top50');
  assert.equal(tierFor(51, 100), null);
  assert.equal(tierFor(1, 3).tier, 'top1'); // bảng nhỏ: hạng 1 vẫn Top 1%
  assert.equal(tierFor(2, 3).tier, 'top50');
});

test('cron tuần: chia bậc quà và gửi mail; chạy lại không gửi trùng; nhận quà', async () => {
  const env = makeEnv();
  const ps = [];
  for (let i = 1; i <= 100; i++) {
    const p = await newAccount(env);
    ps.push(p);
    const r = await call(env, 'POST', '/api/leaderboard/submit', {
      token: p.token,
      body: { board: 'rift_week', class_id: 'warrior', score: i * 10, duration_s: 600, level: 30, power: 3000 },
    });
    assert.equal(r.status, 200);
  }
  // Một bảng khác chỉ 1 người.
  await call(env, 'POST', '/api/leaderboard/submit', {
    token: ps[0].token, body: { board: 'spire', class_id: 'warrior', score: 12, duration_s: 900, level: 30, power: 3000 },
  });

  // Gọi qua scheduled() như Cloudflare gọi vào Thứ Hai 00:00 UTC tuần sau.
  const pending = [];
  await worker.scheduled({ scheduledTime: nextMondayMs(), cron: '0 0 * * 1' }, env, { waitUntil: (p) => pending.push(p) });
  await Promise.all(pending);

  const tierCount = (t) => env.DB.count('mail', "json_extract(meta, '$.tier') = ? AND json_extract(meta, '$.board') = 'rift_week'", t);
  assert.equal(tierCount('top1'), 1);
  assert.equal(tierCount('top5'), 4);
  assert.equal(tierCount('top10'), 5);
  assert.equal(tierCount('top50'), 40);
  assert.equal(env.DB.count('mail'), 51);

  // Chạy lại → không gửi thêm.
  const again = await runWeeklyCron(env, nextMondayMs());
  assert.equal(again.week_id, weekIdOf(Date.now()));
  assert.equal(again.mailed, 0);
  assert.equal(env.DB.count('mail'), 51);

  // Hạng 1 (score 1000) là ps[99].
  const top = ps[99];
  const list = await call(env, 'GET', '/api/mail', { token: top.token });
  assert.equal(list.status, 200);
  assert.equal(list.json.mail.length, 1);
  const m = list.json.mail[0];
  assert.match(m.id, /^[0-9a-f]{32}$/);
  assert.match(m.title, /Quà Bảng Xếp Hạng Tuần/);
  assert.equal(typeof m.body, 'string');
  assert.equal(typeof m.created_at, 'number');
  assert.deepEqual(m.rewards, [{ id: 'avatar_frame_top1', qty: 1 }, { id: 'aura_top1', qty: 1 }, { id: 'stone_affix_lock', qty: 5 }]);
  assert.equal(m.meta.tier, 'top1');

  // ps[0]: hạng 100 ở rift (không quà) nhưng hạng 1/1 ở spire.
  const low = await call(env, 'GET', '/api/mail', { token: ps[0].token });
  assert.equal(low.json.mail.length, 1);
  assert.equal(low.json.mail[0].meta.board, 'spire');

  // Người khác không nhận được thư của top.
  assert.equal((await call(env, 'POST', '/api/mail/claim', { token: ps[0].token, body: { id: m.id } })).status, 404);
  const claim = await call(env, 'POST', '/api/mail/claim', { token: top.token, body: { id: m.id } });
  assert.deepEqual(claim.json, { ok: true, rewards: m.rewards });
  const twice = await call(env, 'POST', '/api/mail/claim', { token: top.token, body: { id: m.id } });
  assert.equal(twice.status, 409);
  assert.equal(twice.json.error, 'already_claimed');
  assert.deepEqual((await call(env, 'GET', '/api/mail', { token: top.token })).json.mail, []);
});

test('season/current: tính theo EPOCH 30 ngày, bảng season ghi đè được', async () => {
  const env = makeEnv();
  const r = await call(env, 'GET', '/api/season/current');
  const t = Math.floor(Date.now() / 1000);
  const idx = Math.floor((t - 1767225600) / (30 * 86400));
  assert.deepEqual(r.json, { ok: true, season_id: 'S' + idx, starts_at: 1767225600 + idx * 2592000, ends_at: 1767225600 + (idx + 1) * 2592000 });
  await env.DB.prepare('INSERT INTO season (season_id, starts_at, ends_at) VALUES (?, ?, ?)').bind('S_XMAS', t - 10, t + 1000).run();
  const o = await call(env, 'GET', '/api/season/current');
  assert.deepEqual(o.json, { ok: true, season_id: 'S_XMAS', starts_at: t - 10, ends_at: t + 1000 });
});
