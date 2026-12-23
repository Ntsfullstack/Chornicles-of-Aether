// Bảng Xếp Hạng Tuần theo lớp + sanity check chống gian lận cơ bản.

import { HttpError, ok, readJson, reqInt, reqNum, reqStr, cleanName, nowSec, CLASS_ID_RE } from './http.js';
import { weekIdOf, parseWeekId } from './week.js';
import { sha256Hex } from './crypto.js';

/**
 * Hằng số sanity check (chỉnh theo dữ liệu thật sau Soft Launch):
 *   - duration_s < min_duration_s  → "rejected" (chạy quá nhanh, không thể có thật)
 *   - duration_s > max_duration_s  → "rejected"
 *   - score > score_base + level * score_per_level + power * score_per_power → "rejected"
 * rift_week: điểm Rạn Nứt Aether Tuần (5 phòng). spire: tầng cao nhất Tháp Aether (tối đa 100).
 */
export const BOARD_RULES = Object.freeze({
  rift_week: { min_duration_s: 60, max_duration_s: 4 * 3600, score_base: 5000, score_per_level: 1000, score_per_power: 2, score_max: 10_000_000 },
  spire: { min_duration_s: 20, max_duration_s: 6 * 3600, score_base: 10, score_per_level: 2, score_per_power: 0.01, score_max: 100 },
});
export const LEVEL_MAX = 200;
export const POWER_MAX = 10_000_000;
export const TOP_N = 50;

export function scoreCap(board, level, power) {
  const r = BOARD_RULES[board];
  return Math.min(r.score_max, Math.floor(r.score_base + level * r.score_per_level + power * r.score_per_power));
}

/** Kiểm tra một lần nộp điểm; trả null nếu hợp lệ, hoặc lý do bị từ chối. */
export function sanityCheck({ board, score, duration_s, level, power }) {
  const r = BOARD_RULES[board];
  if (!r) return 'board';
  if (duration_s < r.min_duration_s) return 'too_fast';
  if (duration_s > r.max_duration_s) return 'too_slow';
  if (score > scoreCap(board, level, power)) return 'score_cap';
  return null;
}

function parseBoard(v) {
  if (typeof v !== 'string' || !Object.prototype.hasOwnProperty.call(BOARD_RULES, v)) {
    throw new HttpError(400, 'bad_request', { field: 'board' });
  }
  return v;
}

/** Thứ hạng (1 = nhất) theo score DESC, duration_s ASC, updated_at ASC, account_id ASC. */
async function rankOf(env, week_id, board, class_id, row) {
  const better = await env.DB.prepare(
    `SELECT COUNT(*) AS n FROM leaderboard WHERE week_id = ? AND board = ? AND class_id = ? AND (
       score > ? OR (score = ? AND (duration_s < ? OR (duration_s = ? AND (updated_at < ? OR (updated_at = ? AND account_id < ?))))))`,
  ).bind(week_id, board, class_id, row.score, row.score, row.duration_s, row.duration_s,
    row.updated_at, row.updated_at, row.account_id).first();
  const total = await env.DB.prepare('SELECT COUNT(*) AS n FROM leaderboard WHERE week_id = ? AND board = ? AND class_id = ?')
    .bind(week_id, board, class_id).first();
  const rank = Number(better.n) + 1;
  const n = Math.max(1, Number(total.n));
  return { rank, total: n, percentile: percentileOf(rank, n) };
}

/** percentile = "Top X%" = rank / total * 100, làm tròn 2 chữ số (càng nhỏ càng giỏi). */
export function percentileOf(rank, total) {
  return Math.round((rank / total) * 10000) / 100;
}

/** POST /api/leaderboard/submit */
export async function handleSubmit(request, env, auth) {
  const body = await readJson(request);
  const board = parseBoard(body.board);
  const class_id = reqStr(body, 'class_id', CLASS_ID_RE, 32);
  const score = Math.floor(reqNum(body, 'score', 0, 1e12));
  const duration_s = Math.floor(reqNum(body, 'duration_s', 0, 1e9));
  const level = reqInt(body, 'level', 1, LEVEL_MAX);
  const power = Math.floor(reqNum(body, 'power', 0, POWER_MAX));

  const reason = sanityCheck({ board, score, duration_s, level, power });
  if (reason) throw new HttpError(422, 'rejected', { reason });

  const week_id = weekIdOf(Date.now());
  const t = nowSec();
  let name = cleanName(body.name); // tuỳ chọn, ngoài contract
  if (!name) {
    const acc = await env.DB.prepare('SELECT display_name FROM accounts WHERE account_id = ?').bind(auth.account_id).first();
    name = cleanName(acc && acc.display_name) || 'Lữ Khách ' + (await sha256Hex(auth.account_id)).slice(0, 4).toUpperCase();
  }

  // Chỉ giữ thành tích tốt nhất trong tuần (điểm cao hơn, hoặc bằng điểm mà nhanh hơn).
  await env.DB.prepare(
    `INSERT INTO leaderboard (week_id, board, class_id, account_id, name, score, duration_s, level, power, updated_at)
     VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
     ON CONFLICT(week_id, board, class_id, account_id) DO UPDATE SET
       name = excluded.name, score = excluded.score, duration_s = excluded.duration_s,
       level = excluded.level, power = excluded.power, updated_at = excluded.updated_at
     WHERE excluded.score > leaderboard.score
        OR (excluded.score = leaderboard.score AND excluded.duration_s < leaderboard.duration_s)`,
  ).bind(week_id, board, class_id, auth.account_id, name, score, duration_s, level, power, t).run();

  const best = await env.DB.prepare(
    'SELECT account_id, score, duration_s, updated_at FROM leaderboard WHERE week_id = ? AND board = ? AND class_id = ? AND account_id = ?',
  ).bind(week_id, board, class_id, auth.account_id).first();
  const { rank, percentile } = await rankOf(env, week_id, board, class_id, best);
  return ok(env, { rank, percentile });
}

/** GET /api/leaderboard/:board/:class_id?week= */
export async function handleGetBoard(request, env, auth, url, params) {
  const board = parseBoard(params.board);
  const class_id = params.class_id;
  if (!CLASS_ID_RE.test(class_id)) throw new HttpError(400, 'bad_request', { field: 'class_id' });
  const wq = url.searchParams.get('week');
  let week_id = weekIdOf(Date.now());
  if (wq) {
    if (!parseWeekId(wq)) throw new HttpError(400, 'bad_request', { field: 'week' });
    week_id = wq;
  }
  const { results } = await env.DB.prepare(
    `SELECT name, score, level FROM leaderboard WHERE week_id = ? AND board = ? AND class_id = ?
     ORDER BY score DESC, duration_s ASC, updated_at ASC, account_id ASC LIMIT ?`,
  ).bind(week_id, board, class_id, TOP_N).all();
  const entries = (results || []).map((r, i) => ({ rank: i + 1, name: r.name, score: r.score, level: r.level }));

  let me = null;
  if (auth) {
    const mine = await env.DB.prepare(
      'SELECT account_id, score, duration_s, updated_at FROM leaderboard WHERE week_id = ? AND board = ? AND class_id = ? AND account_id = ?',
    ).bind(week_id, board, class_id, auth.account_id).first();
    if (mine) {
      const r = await rankOf(env, week_id, board, class_id, mine);
      me = { rank: r.rank, percentile: r.percentile };
    }
  }
  return ok(env, { week_id, entries, me });
}

// ---------- Quà tuần (cron Thứ Hai 00:00 UTC) ----------

export const BOARD_TITLES = { rift_week: 'Rạn Nứt Aether Tuần', spire: 'Tháp Aether' };

/** Bậc quà theo thứ tự ưu tiên. cutoff = max(1, ceil(total * pct / 100)) nên hạng 1 luôn được Top 1%. */
export const PRIZE_TIERS = [
  { tier: 'top1', pct: 1, rewards: [{ id: 'avatar_frame_top1', qty: 1 }, { id: 'aura_top1', qty: 1 }, { id: 'stone_affix_lock', qty: 5 }] },
  { tier: 'top5', pct: 5, rewards: [{ id: 'avatar_frame_top5', qty: 1 }, { id: 'aura_top5', qty: 1 }, { id: 'stone_affix_lock', qty: 3 }] },
  { tier: 'top10', pct: 10, rewards: [{ id: 'avatar_frame_top10', qty: 1 }, { id: 'stone_affix_lock', qty: 2 }] },
  { tier: 'top50', pct: 50, rewards: [{ id: 'stone_affix_lock', qty: 1 }] },
];

export function tierFor(rank, total) {
  for (const t of PRIZE_TIERS) {
    if (rank <= Math.max(1, Math.ceil((total * t.pct) / 100))) return t;
  }
  return null;
}

/**
 * Chốt bảng của week_id và gửi quà vào mail. Chạy lại nhiều lần vẫn an toàn (dedupe_key UNIQUE).
 * Trả { week_id, groups, mailed }.
 */
export async function distributeWeeklyPrizes(env, week_id, randomId) {
  const { results: groups } = await env.DB.prepare(
    'SELECT board, class_id, COUNT(*) AS n FROM leaderboard WHERE week_id = ? GROUP BY board, class_id',
  ).bind(week_id).all();
  const t = nowSec();
  let mailed = 0;
  for (const g of groups || []) {
    const total = Number(g.n);
    const limit = Math.max(1, Math.ceil(total * 0.5));
    const { results: rows } = await env.DB.prepare(
      `SELECT account_id FROM leaderboard WHERE week_id = ? AND board = ? AND class_id = ?
       ORDER BY score DESC, duration_s ASC, updated_at ASC, account_id ASC LIMIT ?`,
    ).bind(week_id, g.board, g.class_id, limit).all();
    const stmts = [];
    (rows || []).forEach((r, i) => {
      const rank = i + 1;
      const tier = tierFor(rank, total);
      if (!tier) return;
      const boardTitle = BOARD_TITLES[g.board] || g.board;
      const title = `Quà Bảng Xếp Hạng Tuần ${week_id}`;
      const body = `Bạn đạt hạng ${rank}/${total} (Top ${tier.pct}%) ở ${boardTitle}, lớp ${g.class_id}. Cảm ơn đã tham gia!`;
      const meta = { kind: 'leaderboard', week_id, board: g.board, class_id: g.class_id, tier: tier.tier, rank, total };
      stmts.push(
        env.DB.prepare(
          `INSERT OR IGNORE INTO mail (id, account_id, title, body, rewards, meta, dedupe_key, created_at)
           VALUES (?, ?, ?, ?, ?, ?, ?, ?)`,
        ).bind(randomId(), r.account_id, title, body, JSON.stringify(tier.rewards), JSON.stringify(meta),
          `lb:${week_id}:${g.board}:${g.class_id}:${r.account_id}`, t),
      );
    });
    for (let i = 0; i < stmts.length; i += 50) {
      const res = await env.DB.batch(stmts.slice(i, i + 50));
      for (const x of res) mailed += (x.meta && x.meta.changes) || 0;
    }
  }
  return { week_id, groups: (groups || []).length, mailed };
}
