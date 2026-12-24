// Route quản trị (chỉ đọc). Bật khi đặt secret ADMIN_TOKEN (`wrangler secret put ADMIN_TOKEN`);
// không đặt → mọi route admin trả 404 như không tồn tại. Gửi header `X-Admin-Token: <token>`.

import { HttpError, ok } from './http.js';
import { sha256Hex } from './crypto.js';
import { weekIdOf, parseWeekId } from './week.js';
import { parseBoard, scoreCap } from './leaderboard.js';
import { rulesFor } from './board_rules.js';
import { distribution } from './stats.js';
import { CLASS_ID_RE } from './http.js';

const ADMIN_ROW_CAP = 200000;

export async function requireAdmin(request, env) {
  const expected = env && env.ADMIN_TOKEN;
  if (!expected || String(expected).length < 16) throw new HttpError(404, 'not_found');
  const got = request.headers.get('X-Admin-Token') || '';
  // So sánh hash cùng độ dài, không thoát sớm theo từng ký tự.
  const [a, b] = await Promise.all([sha256Hex('adm:' + got), sha256Hex('adm:' + expected)]);
  let diff = 0;
  for (let i = 0; i < a.length; i++) diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  if (!got || diff !== 0) throw new HttpError(403, 'forbidden');
}

/** GET /api/admin/leaderboard/stats?board=&week=&class_id= */
export async function handleLeaderboardStats(request, env, auth, url) {
  await requireAdmin(request, env);
  const board = parseBoard(url.searchParams.get('board') || '');
  const wq = url.searchParams.get('week');
  let week_id = weekIdOf(Date.now());
  if (wq) {
    if (!parseWeekId(wq)) throw new HttpError(400, 'bad_request', { field: 'week' });
    week_id = wq;
  }
  const class_id = url.searchParams.get('class_id');
  if (class_id !== null && !CLASS_ID_RE.test(class_id)) throw new HttpError(400, 'bad_request', { field: 'class_id' });
  const rules = rulesFor(env);
  const sql = `SELECT class_id, score, duration_s, level, power FROM leaderboard WHERE week_id = ? AND board = ?${class_id ? ' AND class_id = ?' : ''} LIMIT ?`;
  const args = class_id ? [week_id, board, class_id, ADMIN_ROW_CAP] : [week_id, board, ADMIN_ROW_CAP];
  const { results } = await env.DB.prepare(sql).bind(...args).all();
  const rows = results || [];
  const by_class = {};
  for (const r of rows) by_class[r.class_id] = (by_class[r.class_id] || 0) + 1;
  return ok(env, {
    board,
    week_id,
    class_id: class_id || null,
    count: rows.length,
    truncated: rows.length >= ADMIN_ROW_CAP,
    rules: rules[board],
    score: distribution(rows.map((r) => r.score)),
    duration_s: distribution(rows.map((r) => r.duration_s)),
    level: distribution(rows.map((r) => r.level)),
    power: distribution(rows.map((r) => r.power)),
    // score / trần điểm hiện tại: gần 1.0 nghĩa là trần đang sát với người chơi thật.
    cap_ratio: distribution(rows.map((r) => r.score / Math.max(1, scoreCap(board, r.level, r.power, rules)))),
    by_class,
  });
}

/** GET /api/admin/analytics/daily?from=YYYY-MM-DD&to=YYYY-MM-DD */
export async function handleAnalyticsDaily(request, env, auth, url) {
  await requireAdmin(request, env);
  const DAY_RE = /^\d{4}-\d{2}-\d{2}$/;
  const to = url.searchParams.get('to') || new Date().toISOString().slice(0, 10);
  const from = url.searchParams.get('from') || new Date(Date.now() - 13 * 86400000).toISOString().slice(0, 10);
  if (!DAY_RE.test(from)) throw new HttpError(400, 'bad_request', { field: 'from' });
  if (!DAY_RE.test(to)) throw new HttpError(400, 'bad_request', { field: 'to' });
  const { results } = await env.DB.prepare(
    'SELECT day, name, count, uniques, aggregates FROM analytics_daily WHERE day >= ? AND day <= ? ORDER BY day, name LIMIT 5000',
  ).bind(from, to).all();
  const rows = (results || []).map((r) => {
    let aggregates = {};
    try { aggregates = JSON.parse(r.aggregates) || {}; } catch (_) { aggregates = {}; }
    return { day: r.day, name: r.name, count: r.count, uniques: r.uniques, aggregates };
  });
  return ok(env, { from, to, rows });
}
