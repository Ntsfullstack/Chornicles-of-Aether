// Analytics nhẹ (Đợt D): nhận lô sự kiện đã lọc theo danh sách cho phép, lưu thô 30 ngày, cron gộp theo ngày.
// Quyền riêng tư: chỉ lưu hash rút gọn của account_id (có muối ANALYTICS_SALT nếu đặt), ngày, tên sự kiện
// và vài prop số/chuỗi ngắn đã được cho phép. Không IP, không device_id, không văn bản tự do.

import { HttpError, ok, readJson, nowSec } from './http.js';
import { sha256Hex } from './crypto.js';
import { distribution, percentile } from './stats.js';

export const MAX_EVENTS = 50;
export const MAX_BATCH_BYTES = 32 * 1024;
export const RAW_RETENTION_DAYS = 30;
const MAX_STR = 48;
const MAX_ABS_NUM = 1e9;

/** Danh sách sự kiện và prop cho phép. 'num' | 'bool' | 'str' | 'scalar' (num hoặc str). */
export const EVENT_SCHEMA = Object.freeze({
  session_start: {},
  tutorial_stage: { stage: 'scalar' },
  rift_run_end: { rooms: 'num', duration_s: 'num', weekly: 'bool', completed: 'bool' },
  spire_floor: { floor: 'num' },
  season_level: { level: 'num' },
  dungeon_clear: { difficulty: 'scalar' },
  village_upgrade: { building: 'str', level: 'num' },
  purchase_stub_tapped: { product: 'str' },
});

export async function analyticsAccountHash(env, account_id) {
  return (await sha256Hex('an:' + ((env && env.ANALYTICS_SALT) || '') + ':' + account_id)).slice(0, 16);
}

export function dayOf(unix) {
  return new Date(unix * 1000).toISOString().slice(0, 10);
}

function cleanValue(kind, v) {
  if ((kind === 'num' || kind === 'scalar') && typeof v === 'number' && Number.isFinite(v)) {
    return Math.max(-MAX_ABS_NUM, Math.min(MAX_ABS_NUM, v));
  }
  if (kind === 'bool') {
    if (typeof v === 'boolean') return v;
    if (v === 0 || v === 1) return v === 1;
    return undefined;
  }
  if ((kind === 'str' || kind === 'scalar') && typeof v === 'string') {
    // eslint-disable-next-line no-control-regex
    const s = v.replace(/[\u0000-\u001f\u007f]/g, '').trim().slice(0, MAX_STR);
    return s.length ? s : undefined;
  }
  return undefined;
}

/** Lọc một sự kiện. Trả null nếu tên không được phép. */
export function sanitizeEvent(ev, t) {
  if (!ev || typeof ev !== 'object' || Array.isArray(ev)) return null;
  const schema = typeof ev.name === 'string' && Object.prototype.hasOwnProperty.call(EVENT_SCHEMA, ev.name) ? EVENT_SCHEMA[ev.name] : null;
  if (!schema) return null;
  const props = {};
  const src = ev.props && typeof ev.props === 'object' && !Array.isArray(ev.props) ? ev.props : {};
  for (const [k, kind] of Object.entries(schema)) {
    const v = cleanValue(kind, src[k]);
    if (v !== undefined) props[k] = v;
  }
  // t của client (unix s); lệch quá 30 ngày về trước hoặc 1 giờ về sau → dùng giờ server.
  let et = typeof ev.t === 'number' && Number.isFinite(ev.t) ? Math.floor(ev.t) : t;
  if (et < t - RAW_RETENTION_DAYS * 86400 || et > t + 3600) et = t;
  return { name: ev.name, props, t: et };
}

/** POST /api/analytics/batch {events: [{name, t, props}]} → {ok, accepted, dropped} */
export async function handleBatch(request, env, auth) {
  const body = await readJson(request, MAX_BATCH_BYTES);
  const events = body.events;
  if (!Array.isArray(events)) throw new HttpError(400, 'bad_request', { field: 'events' });
  if (events.length > MAX_EVENTS) throw new HttpError(413, 'too_many_events', { max: MAX_EVENTS });
  const t = nowSec();
  const hash = await analyticsAccountHash(env, auth.account_id);
  const stmts = [];
  let dropped = 0;
  for (const raw of events) {
    const ev = sanitizeEvent(raw, t);
    if (!ev) { dropped++; continue; }
    stmts.push(env.DB.prepare(
      'INSERT INTO analytics_events (account_hash, day, name, props, t, received_at) VALUES (?, ?, ?, ?, ?, ?)',
    ).bind(hash, dayOf(ev.t), ev.name, JSON.stringify(ev.props), ev.t, t));
  }
  if (stmts.length) await env.DB.batch(stmts);
  return ok(env, { accepted: stmts.length, dropped });
}

/** Gộp một ngày: count, uniques, và với mỗi prop số {avg, p50, p90, max}; prop bool → số lần true. */
export async function rollupDay(env, day, t = nowSec()) {
  const { results } = await env.DB.prepare(
    'SELECT name, account_hash, props FROM analytics_events WHERE day = ?',
  ).bind(day).all();
  const byName = new Map();
  for (const r of results || []) {
    let g = byName.get(r.name);
    if (!g) { g = { count: 0, uniq: new Set(), nums: {}, trues: {} }; byName.set(r.name, g); }
    g.count++;
    g.uniq.add(r.account_hash);
    let props = {};
    try { props = JSON.parse(r.props) || {}; } catch (_) { props = {}; }
    for (const [k, v] of Object.entries(props)) {
      if (typeof v === 'number') (g.nums[k] = g.nums[k] || []).push(v);
      else if (typeof v === 'boolean') g.trues[k] = (g.trues[k] || 0) + (v ? 1 : 0);
    }
  }
  const stmts = [];
  for (const [name, g] of byName) {
    const aggregates = {};
    for (const [k, vals] of Object.entries(g.nums)) {
      vals.sort((a, b) => a - b);
      const d = distribution(vals, [50, 90]);
      aggregates[k] = { avg: d.mean, p50: percentile(vals, 50), p90: percentile(vals, 90), max: d.max };
    }
    for (const [k, n] of Object.entries(g.trues)) aggregates[k + '_true'] = n;
    stmts.push(env.DB.prepare(
      `INSERT INTO analytics_daily (day, name, count, uniques, aggregates, updated_at) VALUES (?, ?, ?, ?, ?, ?)
       ON CONFLICT(day, name) DO UPDATE SET count = excluded.count, uniques = excluded.uniques,
         aggregates = excluded.aggregates, updated_at = excluded.updated_at`,
    ).bind(day, name, g.count, g.uniq.size, JSON.stringify(aggregates), t));
  }
  if (stmts.length) await env.DB.batch(stmts);
  return byName.size;
}

/**
 * Cron hằng ngày: gộp lại các ngày có sự kiện mới nhận trong 3 ngày qua (hôm nay vẫn được gộp lại
 * mỗi lần chạy nên số liệu dần đầy đủ), rồi xoá sự kiện thô cũ hơn 30 ngày.
 */
export async function runAnalyticsCron(env, t = nowSec()) {
  const { results } = await env.DB.prepare(
    'SELECT DISTINCT day FROM analytics_events WHERE received_at >= ? ORDER BY day',
  ).bind(t - 3 * 86400).all();
  let rows = 0;
  for (const r of results || []) rows += await rollupDay(env, r.day, t);
  const del = await env.DB.prepare('DELETE FROM analytics_events WHERE received_at < ?').bind(t - RAW_RETENTION_DAYS * 86400).run();
  return { days: (results || []).length, rows, deleted: (del && del.meta && del.meta.changes) || 0 };
}
